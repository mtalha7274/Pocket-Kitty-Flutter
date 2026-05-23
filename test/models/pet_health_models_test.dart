import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/core/resources/data_state.dart';
import 'package:pet_assistant/data/repositories/remote/pet_health_repository.dart';
import 'package:pet_assistant/models/pet_health_models.dart';
import 'package:pet_assistant/viewmodels/pet_health_view_model.dart';

void main() {
  test('converts between kg and lbs using canonical kg storage', () {
    expect(lbsToKg(22.0462), closeTo(10, 0.001));
    expect(kgToLbs(10), closeTo(22.0462, 0.001));

    final log = PetWeightLog.fromInput(
      petId: 1,
      weight: 22.0462,
      unit: 'lbs',
    );

    expect(log.weightKg, closeTo(10, 0.001));
    expect(log.displayWeight('lbs'), closeTo(22.0462, 0.001));
  });

  test('filters chart logs by selected range and sorts oldest first', () {
    final now = DateTime(2026, 5, 22);
    final logs = [
      _weightLog(petId: 1, daysAgo: 1, now: now),
      _weightLog(petId: 1, daysAgo: 12, now: now),
      _weightLog(petId: 1, daysAgo: 4, now: now),
    ];

    final filtered = PetHealthViewModel.filterWeightLogsByRange(
      logs,
      HealthChartRange.oneWeek,
      now: now,
    );

    expect(filtered.length, 2);
    expect(filtered.first.loggedAt, now.subtract(const Duration(days: 4)));
    expect(filtered.last.loggedAt, now.subtract(const Duration(days: 1)));
  });

  test('formats pet age from estimated birth date', () {
    final pet = PetProfile(
      name: 'Buddy',
      species: 'Dog',
      estimatedBirthDate: DateTime(2024, 5, 22),
    );

    expect(pet.ageLabel(now: DateTime(2026, 5, 22)), '2 years');
  });

  test('tracks reminder completion state for today', () async {
    final now = DateTime(2026, 5, 22, 9);
    final reminder = PetCareReminder(
      id: 10,
      petId: 1,
      title: 'Morning medication',
      reminderType: 'MEDICATION',
      dueAt: now,
      repeatRule: 'DAILY',
    );
    final viewModel = PetHealthViewModel(_FakePetHealthRepository(now));

    expect(viewModel.isReminderCompletedToday(reminder, now: now), isFalse);

    await viewModel.completeReminder(reminder);

    expect(viewModel.isReminderCompletedToday(reminder, now: now), isTrue);
  });
}

PetWeightLog _weightLog({
  required int petId,
  required int daysAgo,
  required DateTime now,
}) {
  return PetWeightLog(
    petId: petId,
    weightKg: 10 + daysAgo.toDouble(),
    sourceWeight: 10 + daysAgo.toDouble(),
    sourceUnit: 'kg',
    loggedAt: now.subtract(Duration(days: daysAgo)),
  );
}

class _FakePetHealthRepository implements PetHealthRepository {
  final DateTime now;

  _FakePetHealthRepository(this.now);

  @override
  Future<DataState<PetCareReminderCompletion>> completeReminder({
    required PetCareReminder reminder,
    DateTime? completedAt,
    String? notes,
  }) async {
    return DataSuccess(
      PetCareReminderCompletion(
        id: 1,
        reminderId: reminder.id!,
        petId: reminder.petId,
        completedOn: now,
        completedAt: completedAt ?? now,
        notes: notes,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
