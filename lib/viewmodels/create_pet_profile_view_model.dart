import 'package:flutter/foundation.dart';

import '../core/constants/view_constants.dart';
import '../core/resources/data_state.dart';
import '../models/pet_health_models.dart';
import 'pet_health_view_model.dart';

class CreatePetProfileViewModel extends ChangeNotifier {
  String _name = '';
  String _species = '';
  String _breed = '';
  int _ageYears = 0;
  int _ageMonths = 0;
  double? _weight;
  String _weightUnit = 'lbs';
  String _healthConditions = '';
  bool _isSubmitting = false;

  String get name => _name;
  String get species => _species;
  String get breed => _breed;
  int get ageYears => _ageYears;
  int get ageMonths => _ageMonths;
  double? get weight => _weight;
  String get weightUnit => _weightUnit;
  String get healthConditions => _healthConditions;
  bool get isSubmitting => _isSubmitting;

  void setName(String value) {
    _name = value.trim();
    notifyListeners();
  }

  void setSpecies(String value) {
    _species = value.trim();
    notifyListeners();
  }

  void setBreed(String value) {
    _breed = value.trim();
    notifyListeners();
  }

  void setAge({required int years, required int months}) {
    _ageYears = years < 0 ? 0 : years;
    _ageMonths = months < 0 ? 0 : months;
    notifyListeners();
  }

  void setWeight({required double value, required String unit}) {
    _weight = value;
    _weightUnit = normalizeWeightUnit(unit);
    notifyListeners();
  }

  void setHealthConditions(String value) {
    _healthConditions = value.trim();
    notifyListeners();
  }

  DateTime? estimatedBirthDate({DateTime? now}) {
    final totalMonths = (_ageYears * 12) + _ageMonths;
    if (totalMonths <= 0) return null;

    final reference = now ?? DateTime.now();
    return DateTime(
      reference.year,
      reference.month - totalMonths,
      reference.day,
    );
  }

  PetProfile buildPet() {
    return PetProfile(
      name: _name,
      species: _species.isEmpty ? ViewConstants.others : _species,
      breed: _breed.isEmpty ? null : _breed,
      estimatedBirthDate: estimatedBirthDate(),
      preferredWeightUnit: _weightUnit,
      notes: _healthConditions.isEmpty ? null : _healthConditions,
    );
  }

  PetWeightLog? buildInitialWeightLog({required int petId}) {
    final currentWeight = _weight;
    if (currentWeight == null || currentWeight <= 0) return null;
    return PetWeightLog.fromInput(
      petId: petId,
      weight: currentWeight,
      unit: _weightUnit,
    );
  }

  PetHealthRecord? buildInitialHealthRecord({required int petId}) {
    if (_healthConditions.isEmpty) return null;
    return PetHealthRecord(
      petId: petId,
      recordType: 'CONDITION',
      title: ViewConstants.knownHealthConditions,
      description: _healthConditions,
      occurredAt: DateTime.now(),
    );
  }

  Future<DataState<PetProfile>> submit(
      PetHealthViewModel healthViewModel) async {
    _isSubmitting = true;
    notifyListeners();

    final placeholderPetId = -1;
    final result = await healthViewModel.createPet(
      pet: buildPet(),
      initialWeightLog: buildInitialWeightLog(petId: placeholderPetId),
      initialHealthRecord: buildInitialHealthRecord(petId: placeholderPetId),
    );

    if (result is DataSuccess) {
      reset();
    } else {
      _isSubmitting = false;
      notifyListeners();
    }

    return result;
  }

  void reset() {
    _name = '';
    _species = '';
    _breed = '';
    _ageYears = 0;
    _ageMonths = 0;
    _weight = null;
    _weightUnit = 'lbs';
    _healthConditions = '';
    _isSubmitting = false;
    notifyListeners();
  }
}
