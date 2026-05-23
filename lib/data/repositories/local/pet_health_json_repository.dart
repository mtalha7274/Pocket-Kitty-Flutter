import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/resources/data_state.dart';
import '../../../models/pet_health_models.dart';
import '../remote/pet_health_repository.dart';

class JsonPetHealthRepository implements PetHealthRepository {
  static const String seedAssetPath = 'assets/mock/pet_health_db.json';
  static const String runtimeFileName = 'pet_health_db.json';

  final File? databaseFile;
  final String? seedJson;

  JsonPetHealthRepository({
    this.databaseFile,
    this.seedJson,
  });

  Future<File> _resolveDatabaseFile() async {
    if (databaseFile != null) {
      await databaseFile!.parent.create(recursive: true);
      if (!await databaseFile!.exists()) {
        await databaseFile!.writeAsString(seedJson ?? _emptyDbJson);
      }
      if (seedJson != null) {
        await _refreshRuntimeSeedIfNeeded(databaseFile!, seedJson!);
      }
      return databaseFile!;
    }

    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/$runtimeFileName');
    final bundledJson = await rootBundle.loadString(seedAssetPath);
    if (!await file.exists()) {
      await file.writeAsString(bundledJson);
    } else {
      await _refreshRuntimeSeedIfNeeded(file, bundledJson);
    }
    return file;
  }

  Future<void> _refreshRuntimeSeedIfNeeded(File file, String seed) async {
    try {
      final runtimeDb =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final seedDb = jsonDecode(seed) as Map<String, dynamic>;
      final runtimeVersion = _seedVersion(runtimeDb);
      final bundledVersion = _seedVersion(seedDb);

      // Temporary dummy DB behavior: during local development, a newer bundled
      // seed replaces the runtime copy so seed pets and sample data stay fresh.
      if (bundledVersion > runtimeVersion) {
        await file.writeAsString(seed);
      }
    } catch (_) {
      await file.writeAsString(seed);
    }
  }

  Future<Map<String, dynamic>> _loadDb() async {
    final file = await _resolveDatabaseFile();
    final raw = await file.readAsString();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return _normalizedDb(decoded);
  }

  Future<void> _saveDb(Map<String, dynamic> db) async {
    final file = await _resolveDatabaseFile();
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(_normalizedDb(db)));
  }

  @override
  Future<DataState<List<PetProfile>>> fetchPets() async {
    try {
      final db = await _loadDb();
      final pets = _list(db, 'pets')
          .map((json) => PetProfile.fromJson(json))
          .toList()
        ..sort((a, b) {
          final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return left.compareTo(right);
        });
      return DataSuccess(pets);
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<PetProfile>> createPet(PetProfile pet) async {
    try {
      final db = await _loadDb();
      final pets = _list(db, 'pets');
      final now = DateTime.now().toUtc().toIso8601String();
      final json = _petToJson(
        pet.copyWith(
          id: _nextId(pets),
          ownerUserId: pet.ownerUserId ?? 1,
          createdAt: DateTime.parse(now),
          updatedAt: DateTime.parse(now),
        ),
      );
      pets.add(json);
      await _saveDb(db);
      return DataSuccess(PetProfile.fromJson(json));
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<PetProfile>> updatePet(PetProfile pet) async {
    try {
      final petId = pet.id;
      if (petId == null) return const DataFailed('Missing pet id');

      final db = await _loadDb();
      final pets = _list(db, 'pets');
      final index = pets.indexWhere((json) => json['id'] == petId);
      if (index == -1) return const DataFailed('Pet not found');

      final existing = PetProfile.fromJson(pets[index]);
      final updated = pet.copyWith(
        ownerUserId: pet.ownerUserId ?? existing.ownerUserId,
        createdAt: existing.createdAt,
        updatedAt: DateTime.now(),
      );
      final json = _petToJson(updated);
      pets[index] = json;
      await _saveDb(db);
      return DataSuccess(PetProfile.fromJson(json));
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<void>> deletePet(int petId) async {
    try {
      final db = await _loadDb();
      _list(db, 'pets').removeWhere((json) => json['id'] == petId);
      _list(db, 'pet_weight_logs')
          .removeWhere((json) => json['pet_id'] == petId);
      _list(db, 'pet_health_records')
          .removeWhere((json) => json['pet_id'] == petId);
      _list(db, 'pet_care_reminders')
          .removeWhere((json) => json['pet_id'] == petId);
      _list(db, 'pet_care_reminder_completions')
          .removeWhere((json) => json['pet_id'] == petId);
      await _saveDb(db);
      return const DataSuccess(null);
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<List<PetWeightLog>>> fetchWeightLogs(
    int petId, {
    int limit = 120,
  }) async {
    try {
      final db = await _loadDb();
      final logs = _list(db, 'pet_weight_logs')
          .where((json) => json['pet_id'] == petId)
          .map((json) => PetWeightLog.fromJson(json))
          .toList()
        ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
      return DataSuccess(logs.take(limit).toList());
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<PetWeightLog>> saveWeightLog(PetWeightLog log) async {
    try {
      final db = await _loadDb();
      final logs = _list(db, 'pet_weight_logs');
      final json = _weightLogToJson(
        log.id == null
            ? _copyWeightLog(log, id: _nextId(logs), createdAt: DateTime.now())
            : log,
      );
      final index = logs.indexWhere((item) => item['id'] == json['id']);
      if (index == -1) {
        logs.add(json);
      } else {
        logs[index] = json;
      }
      await _saveDb(db);
      return DataSuccess(PetWeightLog.fromJson(json));
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<void>> deleteWeightLog(int logId) async {
    try {
      final db = await _loadDb();
      _list(db, 'pet_weight_logs').removeWhere((json) => json['id'] == logId);
      await _saveDb(db);
      return const DataSuccess(null);
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<List<PetHealthRecord>>> fetchHealthRecords(
    int petId, {
    int limit = 60,
  }) async {
    try {
      final db = await _loadDb();
      final records = _list(db, 'pet_health_records')
          .where((json) => json['pet_id'] == petId)
          .map((json) => PetHealthRecord.fromJson(json))
          .toList()
        ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
      return DataSuccess(records.take(limit).toList());
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<PetHealthRecord>> saveHealthRecord(
    PetHealthRecord record,
  ) async {
    try {
      final db = await _loadDb();
      final records = _list(db, 'pet_health_records');
      final now = DateTime.now();
      final json = _healthRecordToJson(
        record.id == null
            ? _copyHealthRecord(
                record,
                id: _nextId(records),
                createdAt: now,
                updatedAt: now,
              )
            : _copyHealthRecord(record, updatedAt: now),
      );
      final index = records.indexWhere((item) => item['id'] == json['id']);
      if (index == -1) {
        records.add(json);
      } else {
        records[index] = json;
      }
      await _saveDb(db);
      return DataSuccess(PetHealthRecord.fromJson(json));
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<PetHealthRecord>> resolveHealthRecord(int recordId) async {
    try {
      final db = await _loadDb();
      final records = _list(db, 'pet_health_records');
      final index = records.indexWhere((json) => json['id'] == recordId);
      if (index == -1) return const DataFailed('Health record not found');

      final record = PetHealthRecord.fromJson(records[index]);
      final updated = _copyHealthRecord(
        record,
        resolvedAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final json = _healthRecordToJson(updated);
      records[index] = json;
      await _saveDb(db);
      return DataSuccess(PetHealthRecord.fromJson(json));
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<void>> deleteHealthRecord(int recordId) async {
    try {
      final db = await _loadDb();
      _list(db, 'pet_health_records')
          .removeWhere((json) => json['id'] == recordId);
      await _saveDb(db);
      return const DataSuccess(null);
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<List<PetCareReminder>>> fetchCareReminders(int petId) async {
    try {
      final db = await _loadDb();
      final reminders = _list(db, 'pet_care_reminders')
          .where((json) => json['pet_id'] == petId)
          .map((json) => PetCareReminder.fromJson(json))
          .where((reminder) => reminder.isActive)
          .toList()
        ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
      return DataSuccess(reminders);
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<PetCareReminder>> saveCareReminder(
    PetCareReminder reminder,
  ) async {
    try {
      final db = await _loadDb();
      final reminders = _list(db, 'pet_care_reminders');
      final now = DateTime.now();
      final json = _careReminderToJson(
        reminder.id == null
            ? _copyCareReminder(
                reminder,
                id: _nextId(reminders),
                createdAt: now,
                updatedAt: now,
              )
            : _copyCareReminder(reminder, updatedAt: now),
      );
      final index = reminders.indexWhere((item) => item['id'] == json['id']);
      if (index == -1) {
        reminders.add(json);
      } else {
        reminders[index] = json;
      }
      await _saveDb(db);
      return DataSuccess(PetCareReminder.fromJson(json));
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<List<PetCareReminderCompletion>>> fetchCompletions(
    int petId, {
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final fromDate = _dateOnly(from);
      final toDate = _dateOnly(to);
      final db = await _loadDb();
      final completions = _list(db, 'pet_care_reminder_completions')
          .where((json) {
            final completedOn = json['completed_on']?.toString() ?? '';
            return json['pet_id'] == petId &&
                completedOn.compareTo(fromDate) >= 0 &&
                completedOn.compareTo(toDate) <= 0;
          })
          .map((json) => PetCareReminderCompletion.fromJson(json))
          .toList()
        ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
      return DataSuccess(completions);
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  @override
  Future<DataState<PetCareReminderCompletion>> completeReminder({
    required PetCareReminder reminder,
    DateTime? completedAt,
    String? notes,
  }) async {
    try {
      final reminderId = reminder.id;
      if (reminderId == null) return const DataFailed('Missing reminder id');

      final db = await _loadDb();
      final completions = _list(db, 'pet_care_reminder_completions');
      final now = completedAt ?? DateTime.now();
      final completedOn = _dateOnly(now);
      final completion = PetCareReminderCompletion(
        id: _nextId(completions),
        reminderId: reminderId,
        petId: reminder.petId,
        completedOn: now,
        completedAt: now,
        notes: notes,
      );
      final json = _completionToJson(completion);
      final index = completions.indexWhere(
        (item) =>
            item['reminder_id'] == reminderId &&
            item['completed_on'] == completedOn,
      );
      if (index == -1) {
        completions.add(json);
      } else {
        json['id'] = completions[index]['id'];
        completions[index] = json;
      }
      await _saveDb(db);
      return DataSuccess(PetCareReminderCompletion.fromJson(json));
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  Map<String, dynamic> _normalizedDb(Map<String, dynamic> db) {
    return {
      'seed_version': _seedVersion(db),
      'pets': _list(db, 'pets'),
      'pet_weight_logs': _list(db, 'pet_weight_logs'),
      'pet_health_records': _list(db, 'pet_health_records'),
      'pet_care_reminders': _list(db, 'pet_care_reminders'),
      'pet_care_reminder_completions':
          _list(db, 'pet_care_reminder_completions'),
    };
  }

  int _seedVersion(Map<String, dynamic> db) =>
      (db['seed_version'] as num?)?.toInt() ?? 0;

  List<Map<String, dynamic>> _list(Map<String, dynamic> db, String key) {
    final value = db[key];
    if (value is! List) {
      final list = <Map<String, dynamic>>[];
      db[key] = list;
      return list;
    }
    final items =
        value.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    db[key] = items;
    return items;
  }

  int _nextId(List<Map<String, dynamic>> items) {
    var maxId = 0;
    for (final item in items) {
      final id = (item['id'] as num?)?.toInt() ?? 0;
      if (id > maxId) maxId = id;
    }
    return maxId + 1;
  }

  Map<String, dynamic> _petToJson(PetProfile pet) {
    return {
      if (pet.id != null) 'id': pet.id,
      if (pet.ownerUserId != null) 'owner_user_id': pet.ownerUserId,
      ...pet.toJson(),
      if (pet.createdAt != null) 'created_at': _iso(pet.createdAt!),
      if (pet.updatedAt != null) 'updated_at': _iso(pet.updatedAt!),
    };
  }

  Map<String, dynamic> _weightLogToJson(PetWeightLog log) {
    return {
      if (log.id != null) 'id': log.id,
      ...log.toJson(),
      if (log.createdAt != null) 'created_at': _iso(log.createdAt!),
    };
  }

  Map<String, dynamic> _healthRecordToJson(PetHealthRecord record) {
    return {
      if (record.id != null) 'id': record.id,
      ...record.toJson(),
      if (record.createdAt != null) 'created_at': _iso(record.createdAt!),
      if (record.updatedAt != null) 'updated_at': _iso(record.updatedAt!),
    };
  }

  Map<String, dynamic> _careReminderToJson(PetCareReminder reminder) {
    return {
      if (reminder.id != null) 'id': reminder.id,
      ...reminder.toJson(),
      if (reminder.createdAt != null) 'created_at': _iso(reminder.createdAt!),
      if (reminder.updatedAt != null) 'updated_at': _iso(reminder.updatedAt!),
    };
  }

  Map<String, dynamic> _completionToJson(PetCareReminderCompletion completion) {
    return {
      if (completion.id != null) 'id': completion.id,
      ...completion.toJson(),
    };
  }

  PetWeightLog _copyWeightLog(
    PetWeightLog log, {
    int? id,
    DateTime? createdAt,
  }) {
    return PetWeightLog(
      id: id ?? log.id,
      petId: log.petId,
      weightKg: log.weightKg,
      sourceWeight: log.sourceWeight,
      sourceUnit: log.sourceUnit,
      notes: log.notes,
      loggedAt: log.loggedAt,
      createdAt: createdAt ?? log.createdAt,
    );
  }

  PetHealthRecord _copyHealthRecord(
    PetHealthRecord record, {
    int? id,
    DateTime? resolvedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PetHealthRecord(
      id: id ?? record.id,
      petId: record.petId,
      recordType: record.recordType,
      title: record.title,
      description: record.description,
      occurredAt: record.occurredAt,
      resolvedAt: resolvedAt ?? record.resolvedAt,
      createdAt: createdAt ?? record.createdAt,
      updatedAt: updatedAt ?? record.updatedAt,
    );
  }

  PetCareReminder _copyCareReminder(
    PetCareReminder reminder, {
    int? id,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PetCareReminder(
      id: id ?? reminder.id,
      petId: reminder.petId,
      title: reminder.title,
      reminderType: reminder.reminderType,
      dueAt: reminder.dueAt,
      repeatRule: reminder.repeatRule,
      notes: reminder.notes,
      isActive: reminder.isActive,
      createdAt: createdAt ?? reminder.createdAt,
      updatedAt: updatedAt ?? reminder.updatedAt,
    );
  }

  String _iso(DateTime date) => date.toUtc().toIso8601String();

  String _dateOnly(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day)
          .toIso8601String()
          .split('T')
          .first;
}

const String _emptyDbJson = '''
{
  "seed_version": 0,
  "pets": [],
  "pet_weight_logs": [],
  "pet_health_records": [],
  "pet_care_reminders": [],
  "pet_care_reminder_completions": []
}
''';
