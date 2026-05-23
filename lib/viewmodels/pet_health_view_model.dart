import 'package:flutter/foundation.dart';

import '../core/constants/view_constants.dart';
import '../core/resources/data_state.dart';
import '../data/repositories/remote/pet_health_repository.dart';
import '../models/pet_health_models.dart';

enum HealthChartRange {
  oneWeek,
  oneMonth,
  sixMonths,
  all,
}

class PetHealthActivity {
  final String title;
  final String subtitle;
  final DateTime occurredAt;
  final String type;

  const PetHealthActivity({
    required this.title,
    required this.subtitle,
    required this.occurredAt,
    required this.type,
  });
}

class PetHealthViewModel extends ChangeNotifier {
  final PetHealthRepository _repository;

  PetHealthViewModel(this._repository);

  List<PetProfile> _pets = [];
  List<PetWeightLog> _weightLogs = [];
  List<PetHealthRecord> _healthRecords = [];
  List<PetCareReminder> _careReminders = [];
  List<PetCareReminderCompletion> _completions = [];
  int? _selectedPetId;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  HealthChartRange _chartRange = HealthChartRange.oneMonth;

  List<PetProfile> get pets => List.unmodifiable(_pets);
  List<PetWeightLog> get weightLogs => List.unmodifiable(_weightLogs);
  List<PetHealthRecord> get healthRecords => List.unmodifiable(_healthRecords);
  List<PetCareReminder> get careReminders => List.unmodifiable(_careReminders);
  List<PetCareReminderCompletion> get completions =>
      List.unmodifiable(_completions);
  int? get selectedPetId => _selectedPetId;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  HealthChartRange get chartRange => _chartRange;

  PetProfile? get selectedPet {
    for (final pet in _pets) {
      if (pet.id == _selectedPetId) return pet;
    }
    return _pets.isNotEmpty ? _pets.first : null;
  }

  PetWeightLog? get latestWeightLog =>
      _weightLogs.isEmpty ? null : _weightLogs.first;

  PetWeightLog? get previousWeightLog =>
      _weightLogs.length < 2 ? null : _weightLogs[1];

  double? get latestWeightChangeKg {
    final latest = latestWeightLog;
    final previous = previousWeightLog;
    if (latest == null || previous == null) return null;
    return latest.weightKg - previous.weightKg;
  }

  List<PetWeightLog> get chartWeightLogs =>
      filterWeightLogsByRange(_weightLogs, _chartRange);

  List<PetHealthRecord> get activeHealthRecords =>
      _healthRecords.where((record) => record.isActive).toList();

  List<PetCareReminder> get todayReminders {
    final now = DateTime.now();
    final reminders = _careReminders
        .where((reminder) => isReminderDueToday(reminder, now: now))
        .toList();
    reminders.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return reminders;
  }

  List<PetHealthActivity> get recentActivity {
    final activities = <PetHealthActivity>[
      ..._weightLogs.take(4).map(
            (log) => PetHealthActivity(
              title: ViewConstants.weightLogged,
              subtitle: '${log.weightKg.toStringAsFixed(1)} kg',
              occurredAt: log.loggedAt,
              type: 'WEIGHT',
            ),
          ),
      ..._healthRecords.take(4).map(
            (record) => PetHealthActivity(
              title: record.title,
              subtitle: record.recordType,
              occurredAt: record.occurredAt,
              type: record.recordType,
            ),
          ),
      ..._completions.take(4).map(
            (completion) => PetHealthActivity(
              title: ViewConstants.reminderCompleted,
              subtitle: '',
              occurredAt: completion.completedAt,
              type: 'REMINDER',
            ),
          ),
    ];

    activities.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return activities.take(6).toList();
  }

  Future<void> ensureLoaded() async {
    if (_hasLoaded || _isLoading) return;
    await loadPets(refresh: true);
  }

  Future<void> loadPets({bool refresh = false}) async {
    if (_isLoading) return;
    if (_hasLoaded && !refresh) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _repository.fetchPets();
    if (result is DataSuccess<List<PetProfile>>) {
      _pets = result.data ?? [];
      _selectedPetId =
          _selectedPetId ?? (_pets.isNotEmpty ? _pets.first.id : null);
      _hasLoaded = true;
      if (_selectedPetId != null) {
        await _loadSelectedPetData(notify: false);
      } else {
        _weightLogs = [];
        _healthRecords = [];
        _careReminders = [];
        _completions = [];
      }
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> selectPet(int petId) async {
    if (_selectedPetId == petId) return;
    _selectedPetId = petId;
    _weightLogs = [];
    _healthRecords = [];
    _careReminders = [];
    _completions = [];
    notifyListeners();
    await _loadSelectedPetData();
  }

  void setChartRange(HealthChartRange range) {
    if (_chartRange == range) return;
    _chartRange = range;
    notifyListeners();
  }

  Future<void> refreshSelectedPet() async {
    await _loadSelectedPetData();
  }

  Future<void> _loadSelectedPetData({bool notify = true}) async {
    final petId = _selectedPetId;
    if (petId == null) return;

    if (notify) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    final now = DateTime.now();
    final completionsFrom = now.subtract(const Duration(days: 1));
    final completionsTo = now.add(const Duration(days: 1));

    final results = await Future.wait<DataState<dynamic>>([
      _repository.fetchWeightLogs(petId),
      _repository.fetchHealthRecords(petId),
      _repository.fetchCareReminders(petId),
      _repository.fetchCompletions(
        petId,
        from: completionsFrom,
        to: completionsTo,
      ),
    ]);

    final weightResult = results[0];
    final recordsResult = results[1];
    final remindersResult = results[2];
    final completionsResult = results[3];

    if (weightResult is DataSuccess<List<PetWeightLog>>) {
      _weightLogs = weightResult.data ?? [];
    } else if (weightResult is DataFailed) {
      _errorMessage = weightResult.error;
    }

    if (recordsResult is DataSuccess<List<PetHealthRecord>>) {
      _healthRecords = recordsResult.data ?? [];
    } else if (recordsResult is DataFailed) {
      _errorMessage = recordsResult.error;
    }

    if (remindersResult is DataSuccess<List<PetCareReminder>>) {
      _careReminders = remindersResult.data ?? [];
    } else if (remindersResult is DataFailed) {
      _errorMessage = remindersResult.error;
    }

    if (completionsResult is DataSuccess<List<PetCareReminderCompletion>>) {
      _completions = completionsResult.data ?? [];
    } else if (completionsResult is DataFailed) {
      _errorMessage = completionsResult.error;
    }

    if (notify) {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<DataState<PetProfile>> createPet({
    required PetProfile pet,
    PetWeightLog? initialWeightLog,
    PetHealthRecord? initialHealthRecord,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _repository.createPet(pet);
    if (result is DataSuccess<PetProfile> && result.data != null) {
      final createdPet = result.data!;
      _pets = [..._pets, createdPet];
      _selectedPetId = createdPet.id;

      final petId = createdPet.id;
      if (petId != null && initialWeightLog != null) {
        await _repository.saveWeightLog(
          PetWeightLog(
            petId: petId,
            weightKg: initialWeightLog.weightKg,
            sourceWeight: initialWeightLog.sourceWeight,
            sourceUnit: initialWeightLog.sourceUnit,
            notes: initialWeightLog.notes,
            loggedAt: initialWeightLog.loggedAt,
          ),
        );
      }

      if (petId != null && initialHealthRecord != null) {
        await _repository.saveHealthRecord(
          PetHealthRecord(
            petId: petId,
            recordType: initialHealthRecord.recordType,
            title: initialHealthRecord.title,
            description: initialHealthRecord.description,
            occurredAt: initialHealthRecord.occurredAt,
          ),
        );
      }

      await _loadSelectedPetData(notify: false);
      _hasLoaded = true;
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isSaving = false;
    notifyListeners();
    return result;
  }

  Future<DataState<PetWeightLog>> logWeight({
    required double weight,
    required String unit,
    DateTime? loggedAt,
    String? notes,
  }) async {
    final petId = _selectedPetId;
    if (petId == null) return const DataFailed(ViewConstants.petNotFound);

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    final log = PetWeightLog.fromInput(
      petId: petId,
      weight: weight,
      unit: unit,
      loggedAt: loggedAt,
      notes: notes,
    );

    final result = await _repository.saveWeightLog(log);
    if (result is DataSuccess<PetWeightLog> && result.data != null) {
      _weightLogs = [result.data!, ..._weightLogs]
        ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isSaving = false;
    notifyListeners();
    return result;
  }

  Future<DataState<PetHealthRecord>> addHealthRecord({
    required String recordType,
    required String title,
    String? description,
    DateTime? occurredAt,
  }) async {
    final petId = _selectedPetId;
    if (petId == null) return const DataFailed(ViewConstants.petNotFound);

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    final record = PetHealthRecord(
      petId: petId,
      recordType: recordType,
      title: title,
      description: description,
      occurredAt: occurredAt ?? DateTime.now(),
    );
    final result = await _repository.saveHealthRecord(record);
    if (result is DataSuccess<PetHealthRecord> && result.data != null) {
      _healthRecords = [result.data!, ..._healthRecords]
        ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isSaving = false;
    notifyListeners();
    return result;
  }

  Future<DataState<PetHealthRecord>> resolveHealthRecord(
    PetHealthRecord record,
  ) async {
    final recordId = record.id;
    if (recordId == null) {
      return const DataFailed(ViewConstants.somethingWentWrong);
    }

    final result = await _repository.resolveHealthRecord(recordId);
    if (result is DataSuccess<PetHealthRecord> && result.data != null) {
      final index = _healthRecords.indexWhere((item) => item.id == recordId);
      if (index != -1) _healthRecords[index] = result.data!;
      notifyListeners();
    }
    return result;
  }

  Future<DataState<PetCareReminder>> addReminder({
    required String title,
    required String reminderType,
    required DateTime dueAt,
    String? repeatRule,
    String? notes,
  }) async {
    final petId = _selectedPetId;
    if (petId == null) return const DataFailed(ViewConstants.petNotFound);

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    final reminder = PetCareReminder(
      petId: petId,
      title: title,
      reminderType: reminderType,
      dueAt: dueAt,
      repeatRule: repeatRule,
      notes: notes,
    );
    final result = await _repository.saveCareReminder(reminder);
    if (result is DataSuccess<PetCareReminder> && result.data != null) {
      _careReminders = [..._careReminders, result.data!]
        ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isSaving = false;
    notifyListeners();
    return result;
  }

  Future<DataState<PetCareReminderCompletion>> completeReminder(
    PetCareReminder reminder,
  ) async {
    if (isReminderCompletedToday(reminder)) {
      final completion = _completions.firstWhere(
        (item) => item.reminderId == reminder.id,
      );
      return DataSuccess(completion);
    }

    final result = await _repository.completeReminder(reminder: reminder);
    if (result is DataSuccess<PetCareReminderCompletion> &&
        result.data != null) {
      _completions = [result.data!, ..._completions];
      notifyListeners();
    }
    return result;
  }

  bool isReminderCompletedToday(PetCareReminder reminder, {DateTime? now}) {
    final reminderId = reminder.id;
    if (reminderId == null) return false;
    final today = now ?? DateTime.now();
    return _completions.any(
      (completion) =>
          completion.reminderId == reminderId &&
          isSameDate(completion.completedOn, today),
    );
  }

  static List<PetWeightLog> filterWeightLogsByRange(
    List<PetWeightLog> logs,
    HealthChartRange range, {
    DateTime? now,
  }) {
    if (range == HealthChartRange.all) {
      return List<PetWeightLog>.from(logs)
        ..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
    }

    final reference = now ?? DateTime.now();
    final cutoff = switch (range) {
      HealthChartRange.oneWeek => reference.subtract(const Duration(days: 7)),
      HealthChartRange.oneMonth => DateTime(
          reference.year,
          reference.month - 1,
          reference.day,
          reference.hour,
          reference.minute,
        ),
      HealthChartRange.sixMonths => DateTime(
          reference.year,
          reference.month - 6,
          reference.day,
          reference.hour,
          reference.minute,
        ),
      HealthChartRange.all => DateTime.fromMillisecondsSinceEpoch(0),
    };

    return logs.where((log) => !log.loggedAt.isBefore(cutoff)).toList()
      ..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
  }

  static bool isReminderDueToday(PetCareReminder reminder, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final repeatRule = reminder.repeatRule?.trim().toUpperCase();
    if (repeatRule == 'DAILY') {
      return !reminder.dueAt.isAfter(endOfDay(reference));
    }
    if (repeatRule == 'WEEKLY') {
      return !reminder.dueAt.isAfter(endOfDay(reference)) &&
          reminder.dueAt.weekday == reference.weekday;
    }
    return isSameDate(reminder.dueAt, reference) ||
        reminder.dueAt.isBefore(startOfDay(reference));
  }

  static DateTime startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

  static bool isSameDate(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;
}
