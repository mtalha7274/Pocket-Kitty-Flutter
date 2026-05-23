import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/core/resources/data_state.dart';
import 'package:pet_assistant/data/repositories/local/pet_health_json_repository.dart';
import 'package:pet_assistant/models/pet_health_models.dart';

void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('pet_health_json_test_');
    dbFile = File('${tempDir.path}/pet_health_db.json');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('creates a pet and assigns an id', () async {
    final repository = JsonPetHealthRepository(databaseFile: dbFile);

    final result = await repository.createPet(
      const PetProfile(
        name: 'Milo',
        species: 'Cat',
        preferredWeightUnit: 'kg',
      ),
    );

    expect(result, isA<DataSuccess<PetProfile>>());
    expect(result.data!.id, 1);
    expect(result.data!.name, 'Milo');
  });

  test('refreshes older runtime seed and exposes bundled seed pets', () async {
    await dbFile.writeAsString('''
{
  "seed_version": 1,
  "pets": [
    {
      "id": 1,
      "owner_user_id": 1,
      "name": "Old Buddy",
      "species": "Dog",
      "preferred_weight_unit": "kg"
    }
  ],
  "pet_weight_logs": [],
  "pet_health_records": [],
  "pet_care_reminders": [],
  "pet_care_reminder_completions": []
}
''');
    final seedJson =
        await File('assets/mock/pet_health_db.json').readAsString();
    final repository = JsonPetHealthRepository(
      databaseFile: dbFile,
      seedJson: seedJson,
    );

    final result = await repository.fetchPets();

    expect(result, isA<DataSuccess<List<PetProfile>>>());
    expect(result.data, hasLength(greaterThanOrEqualTo(2)));
    expect(result.data!.map((pet) => pet.name), containsAll(['Buddy', 'Luna']));
  });

  test('saves weight log and reloads it from the runtime JSON file', () async {
    final repository = JsonPetHealthRepository(databaseFile: dbFile);
    final petResult = await repository.createPet(
      const PetProfile(name: 'Milo', species: 'Cat'),
    );
    final petId = petResult.data!.id!;

    await repository.saveWeightLog(
      PetWeightLog.fromInput(
        petId: petId,
        weight: 12,
        unit: 'lbs',
        loggedAt: DateTime(2026, 5, 22, 9),
      ),
    );

    final freshRepository = JsonPetHealthRepository(databaseFile: dbFile);
    final logsResult = await freshRepository.fetchWeightLogs(petId);

    expect(logsResult, isA<DataSuccess<List<PetWeightLog>>>());
    expect(logsResult.data, hasLength(1));
    expect(logsResult.data!.single.sourceUnit, 'lbs');
    expect(logsResult.data!.single.weightKg, closeTo(lbsToKg(12), 0.001));
  });

  test('upserts one reminder completion per reminder per day', () async {
    final repository = JsonPetHealthRepository(databaseFile: dbFile);
    final petId = (await repository.createPet(
      const PetProfile(name: 'Milo', species: 'Cat'),
    ))
        .data!
        .id!;
    final reminder = (await repository.saveCareReminder(
      PetCareReminder(
        petId: petId,
        title: 'Morning medication',
        reminderType: 'MEDICATION',
        dueAt: DateTime(2026, 5, 22, 9),
      ),
    ))
        .data!;

    await repository.completeReminder(
      reminder: reminder,
      completedAt: DateTime(2026, 5, 22, 9, 30),
    );
    await repository.completeReminder(
      reminder: reminder,
      completedAt: DateTime(2026, 5, 22, 10),
    );

    final completions = await repository.fetchCompletions(
      petId,
      from: DateTime(2026, 5, 22),
      to: DateTime(2026, 5, 22),
    );

    expect(completions, isA<DataSuccess<List<PetCareReminderCompletion>>>());
    expect(completions.data, hasLength(1));
    expect(completions.data!.single.completedAt.hour, 10);
  });
}
