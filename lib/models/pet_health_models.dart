import '../core/utils/helpers.dart';

const double kgToLbsFactor = 2.20462;

double lbsToKg(double lbs) => lbs / kgToLbsFactor;

double kgToLbs(double kg) => kg * kgToLbsFactor;

String normalizeWeightUnit(String unit) {
  final normalized = unit.trim().toLowerCase();
  return normalized == 'lbs' || normalized == 'lb' ? 'lbs' : 'kg';
}

class PetProfile {
  final int? id;
  final int? ownerUserId;
  final String name;
  final String species;
  final String? breed;
  final DateTime? estimatedBirthDate;
  final String preferredWeightUnit;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PetProfile({
    this.id,
    this.ownerUserId,
    required this.name,
    required this.species,
    this.breed,
    this.estimatedBirthDate,
    this.preferredWeightUnit = 'kg',
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  String get displayName {
    final trimmed = name.trim();
    return trimmed.isEmpty ? 'Unknown' : trimmed;
  }

  String ageLabel({DateTime? now}) {
    final birthDate = estimatedBirthDate;
    if (birthDate == null) return '';

    final reference = now ?? DateTime.now();
    var months = (reference.year - birthDate.year) * 12 +
        reference.month -
        birthDate.month;
    if (reference.day < birthDate.day) {
      months -= 1;
    }
    if (months < 0) months = 0;

    if (months < 12) {
      final value = months == 0 ? 1 : months;
      return value == 1 ? '1 month' : '$value months';
    }

    final years = months ~/ 12;
    return years == 1 ? '1 year' : '$years years';
  }

  String subtitle({DateTime? now}) {
    final parts = <String>[
      if ((breed ?? '').trim().isNotEmpty) breed!.trim(),
      if (species.trim().isNotEmpty) species.trim(),
      if (ageLabel(now: now).isNotEmpty) ageLabel(now: now),
    ];
    return parts.join(', ');
  }

  Map<String, dynamic> toJson({int? ownerId}) {
    final resolvedOwnerId = ownerId ?? ownerUserId;
    return {
      if (resolvedOwnerId != null) 'owner_user_id': resolvedOwnerId,
      'name': name.trim(),
      'species': species.trim(),
      if ((breed ?? '').trim().isNotEmpty) 'breed': breed!.trim(),
      if (estimatedBirthDate != null)
        'estimated_birth_date': _dateOnly(estimatedBirthDate!),
      'preferred_weight_unit': normalizeWeightUnit(preferredWeightUnit),
      if ((notes ?? '').trim().isNotEmpty) 'notes': notes!.trim(),
    };
  }

  factory PetProfile.fromJson(Map<String, dynamic> json) {
    return PetProfile(
      id: (json['id'] as num?)?.toInt(),
      ownerUserId: (json['owner_user_id'] as num?)?.toInt(),
      name: json['name'] as String? ?? '',
      species: json['species'] as String? ?? '',
      breed: json['breed'] as String?,
      estimatedBirthDate: _parseDate(json['estimated_birth_date']),
      preferredWeightUnit:
          normalizeWeightUnit(json['preferred_weight_unit'] as String? ?? 'kg'),
      notes: json['notes'] as String?,
      createdAt: _parseDateTime(json['created_at']),
      updatedAt: _parseDateTime(json['updated_at']),
    );
  }

  PetProfile copyWith({
    int? id,
    int? ownerUserId,
    String? name,
    String? species,
    String? breed,
    DateTime? estimatedBirthDate,
    String? preferredWeightUnit,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PetProfile(
      id: id ?? this.id,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      estimatedBirthDate: estimatedBirthDate ?? this.estimatedBirthDate,
      preferredWeightUnit: preferredWeightUnit ?? this.preferredWeightUnit,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class PetWeightLog {
  final int? id;
  final int petId;
  final double weightKg;
  final double sourceWeight;
  final String sourceUnit;
  final String? notes;
  final DateTime loggedAt;
  final DateTime? createdAt;

  const PetWeightLog({
    this.id,
    required this.petId,
    required this.weightKg,
    required this.sourceWeight,
    required this.sourceUnit,
    this.notes,
    required this.loggedAt,
    this.createdAt,
  });

  double displayWeight(String unit) {
    return normalizeWeightUnit(unit) == 'lbs' ? kgToLbs(weightKg) : weightKg;
  }

  Map<String, dynamic> toJson() {
    return {
      'pet_id': petId,
      'weight_kg': weightKg,
      'source_weight': sourceWeight,
      'source_unit': normalizeWeightUnit(sourceUnit),
      if ((notes ?? '').trim().isNotEmpty) 'notes': notes!.trim(),
      'logged_at': loggedAt.toUtc().toIso8601String(),
    };
  }

  factory PetWeightLog.fromJson(Map<String, dynamic> json) {
    return PetWeightLog(
      id: (json['id'] as num?)?.toInt(),
      petId: (json['pet_id'] as num).toInt(),
      weightKg: jsonToDouble(json['weight_kg']) ?? 0,
      sourceWeight: jsonToDouble(json['source_weight']) ??
          (jsonToDouble(json['weight_kg']) ?? 0),
      sourceUnit: normalizeWeightUnit(json['source_unit'] as String? ?? 'kg'),
      notes: json['notes'] as String?,
      loggedAt: _parseDateTime(json['logged_at']) ?? DateTime.now(),
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  factory PetWeightLog.fromInput({
    required int petId,
    required double weight,
    required String unit,
    DateTime? loggedAt,
    String? notes,
  }) {
    final normalizedUnit = normalizeWeightUnit(unit);
    return PetWeightLog(
      petId: petId,
      weightKg: normalizedUnit == 'lbs' ? lbsToKg(weight) : weight,
      sourceWeight: weight,
      sourceUnit: normalizedUnit,
      loggedAt: loggedAt ?? DateTime.now(),
      notes: notes,
    );
  }
}

class PetHealthRecord {
  final int? id;
  final int petId;
  final String recordType;
  final String title;
  final String? description;
  final DateTime occurredAt;
  final DateTime? resolvedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PetHealthRecord({
    this.id,
    required this.petId,
    required this.recordType,
    required this.title,
    this.description,
    required this.occurredAt,
    this.resolvedAt,
    this.createdAt,
    this.updatedAt,
  });

  bool get isActive => resolvedAt == null;

  Map<String, dynamic> toJson() {
    return {
      'pet_id': petId,
      'record_type': recordType.trim().toUpperCase(),
      'title': title.trim(),
      if ((description ?? '').trim().isNotEmpty)
        'description': description!.trim(),
      'occurred_at': occurredAt.toUtc().toIso8601String(),
      if (resolvedAt != null)
        'resolved_at': resolvedAt!.toUtc().toIso8601String(),
    };
  }

  factory PetHealthRecord.fromJson(Map<String, dynamic> json) {
    return PetHealthRecord(
      id: (json['id'] as num?)?.toInt(),
      petId: (json['pet_id'] as num).toInt(),
      recordType: json['record_type'] as String? ?? 'NOTE',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      occurredAt: _parseDateTime(json['occurred_at']) ?? DateTime.now(),
      resolvedAt: _parseDateTime(json['resolved_at']),
      createdAt: _parseDateTime(json['created_at']),
      updatedAt: _parseDateTime(json['updated_at']),
    );
  }
}

class PetCareReminder {
  final int? id;
  final int petId;
  final String title;
  final String reminderType;
  final DateTime dueAt;
  final String? repeatRule;
  final String? notes;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PetCareReminder({
    this.id,
    required this.petId,
    required this.title,
    required this.reminderType,
    required this.dueAt,
    this.repeatRule,
    this.notes,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'pet_id': petId,
      'title': title.trim(),
      'reminder_type': reminderType.trim().toUpperCase(),
      'due_at': dueAt.toUtc().toIso8601String(),
      if ((repeatRule ?? '').trim().isNotEmpty)
        'repeat_rule': repeatRule!.trim(),
      if ((notes ?? '').trim().isNotEmpty) 'notes': notes!.trim(),
      'is_active': isActive,
    };
  }

  factory PetCareReminder.fromJson(Map<String, dynamic> json) {
    return PetCareReminder(
      id: (json['id'] as num?)?.toInt(),
      petId: (json['pet_id'] as num).toInt(),
      title: json['title'] as String? ?? '',
      reminderType: json['reminder_type'] as String? ?? 'OTHER',
      dueAt: _parseDateTime(json['due_at']) ?? DateTime.now(),
      repeatRule: json['repeat_rule'] as String?,
      notes: json['notes'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: _parseDateTime(json['created_at']),
      updatedAt: _parseDateTime(json['updated_at']),
    );
  }
}

class PetCareReminderCompletion {
  final int? id;
  final int reminderId;
  final int petId;
  final DateTime completedOn;
  final DateTime completedAt;
  final String? notes;

  const PetCareReminderCompletion({
    this.id,
    required this.reminderId,
    required this.petId,
    required this.completedOn,
    required this.completedAt,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'reminder_id': reminderId,
      'pet_id': petId,
      'completed_on': _dateOnly(completedOn),
      'completed_at': completedAt.toUtc().toIso8601String(),
      if ((notes ?? '').trim().isNotEmpty) 'notes': notes!.trim(),
    };
  }

  factory PetCareReminderCompletion.fromJson(Map<String, dynamic> json) {
    return PetCareReminderCompletion(
      id: (json['id'] as num?)?.toInt(),
      reminderId: (json['reminder_id'] as num).toInt(),
      petId: (json['pet_id'] as num).toInt(),
      completedOn: _parseDate(json['completed_on']) ?? DateTime.now(),
      completedAt: _parseDateTime(json['completed_at']) ?? DateTime.now(),
      notes: json['notes'] as String?,
    );
  }
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}

String _dateOnly(DateTime date) {
  final utc = DateTime.utc(date.year, date.month, date.day);
  return utc.toIso8601String().split('T').first;
}
