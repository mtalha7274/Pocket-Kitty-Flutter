import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/resources/data_state.dart';
import 'package:pet_assistant/data/managers/local/shared_preference.dart';
import 'package:pet_assistant/data/repositories/local/theme.dart';
import 'package:pet_assistant/data/repositories/remote/pet_health_repository.dart';
import 'package:pet_assistant/main.dart';
import 'package:pet_assistant/models/pet_health_models.dart';
import 'package:pet_assistant/viewmodels/pet_health_view_model.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/views/health.dart';
import 'package:pet_assistant/widgets/health/weight_progress_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('health dashboard uses one primary action entry point',
      (tester) async {
    await _pumpWithProviders(tester, const HealthScreen());

    expect(find.byKey(const Key('health_add_update_button')), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
    expect(find.byKey(const Key('health_actions_sheet')), findsNothing);

    await tester.tap(find.byKey(const Key('health_add_update_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('health_actions_sheet')), findsOneWidget);
  });

  testWidgets('current weight card stays focused on weight only',
      (tester) async {
    await _pumpWithProviders(tester, const HealthScreen());

    final weightCard = find.byKey(const Key('health_current_weight_card'));
    expect(weightCard, findsOneWidget);
    expect(
      find.descendant(
        of: weightCard,
        matching: find.text(ViewConstants.todaysTasks),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: weightCard,
        matching: find.text(ViewConstants.activeHealthRecords),
      ),
      findsNothing,
    );
    expect(find.byKey(const Key('health_weight_history_icon')), findsOneWidget);
    expect(find.byKey(const Key('health_tasks_summary_card')), findsOneWidget);
    expect(
      find.byKey(const Key('health_records_summary_card')),
      findsOneWidget,
    );
  });

  testWidgets('task and record summaries open focused detail screens',
      (tester) async {
    await _pumpWithProviders(tester, const HealthScreen());

    final taskSummary = find.byKey(const Key('health_tasks_summary_card'));
    await tester.ensureVisible(taskSummary);
    await tester.tap(taskSummary);
    await tester.pumpAndSettle();
    expect(find.byType(CareRemindersScreen), findsOneWidget);

    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();

    final recordSummary = find.byKey(const Key('health_records_summary_card'));
    await tester.ensureVisible(recordSummary);
    await tester.tap(recordSummary);
    await tester.pumpAndSettle();
    expect(find.byType(HealthRecordsScreen), findsOneWidget);
  });

  testWidgets('focused detail screens render empty states', (tester) async {
    final repository = _FakePetHealthRepository(
      reminders: const [],
      records: const [],
    );

    await _pumpWithProviders(
      tester,
      const CareRemindersScreen(),
      repository: repository,
      preload: true,
    );

    expect(find.text(ViewConstants.noRemindersToday), findsOneWidget);

    await _pumpWithProviders(
      tester,
      const HealthRecordsScreen(),
      repository: repository,
      preload: true,
    );

    expect(find.text(ViewConstants.noHealthRecords), findsOneWidget);
  });

  testWidgets('weight progress history action is a gesture chip',
      (tester) async {
    final themeProvider = await _buildThemeProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>.value(
        value: themeProvider,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          home: Scaffold(
            body: WeightProgressCard(
              logs: const [],
              selectedRange: HealthChartRange.oneMonth,
              onRangeChanged: (_) {},
              displayUnit: 'kg',
              onHistoryTap: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('weight_history_chip')), findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
  });
}

Future<void> _pumpWithProviders(
  WidgetTester tester,
  Widget home, {
  _FakePetHealthRepository? repository,
  bool preload = false,
}) async {
  final themeProvider = await _buildThemeProvider();
  final viewModel =
      PetHealthViewModel(repository ?? _FakePetHealthRepository());
  if (preload) {
    await viewModel.loadPets(refresh: true);
  }

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ChangeNotifierProvider<PetHealthViewModel>.value(value: viewModel),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        home: home,
      ),
    ),
  );

  await tester.pump();
  await tester.pumpAndSettle();
}

Future<ThemeProvider> _buildThemeProvider() async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  return ThemeProvider(
    ThemeRepo(SharedPreferenceManager(preferences)),
  );
}

class _FakePetHealthRepository implements PetHealthRepository {
  _FakePetHealthRepository({
    this.records,
    this.reminders,
  });

  final _now = DateTime.now();
  final List<PetHealthRecord>? records;
  final List<PetCareReminder>? reminders;

  @override
  Future<DataState<List<PetProfile>>> fetchPets() async {
    return DataSuccess([
      PetProfile(
        id: 1,
        name: 'Buddy',
        species: 'Dog',
        breed: 'Golden Retriever',
        estimatedBirthDate: DateTime(2024, 5, 22),
        preferredWeightUnit: 'kg',
      ),
      PetProfile(
        id: 2,
        name: 'Luna',
        species: 'Cat',
        breed: 'Domestic Shorthair',
        estimatedBirthDate: DateTime(2022, 9, 10),
        preferredWeightUnit: 'lbs',
      ),
    ]);
  }

  @override
  Future<DataState<List<PetWeightLog>>> fetchWeightLogs(
    int petId, {
    int limit = 120,
  }) async {
    return DataSuccess([
      PetWeightLog.fromInput(
        petId: petId,
        weight: 15.2,
        unit: 'kg',
        loggedAt: _now,
      ),
      PetWeightLog.fromInput(
        petId: petId,
        weight: 15.0,
        unit: 'kg',
        loggedAt: _now.subtract(const Duration(days: 7)),
      ),
    ]);
  }

  @override
  Future<DataState<List<PetHealthRecord>>> fetchHealthRecords(
    int petId, {
    int limit = 60,
  }) async {
    return DataSuccess(records ??
        [
          PetHealthRecord(
            id: 1,
            petId: petId,
            recordType: 'CONDITION',
            title: 'Seasonal allergies',
            occurredAt: _now.subtract(const Duration(days: 3)),
          ),
        ]);
  }

  @override
  Future<DataState<List<PetCareReminder>>> fetchCareReminders(int petId) async {
    return DataSuccess(reminders ??
        [
          PetCareReminder(
            id: 1,
            petId: petId,
            title: 'Morning feeding',
            reminderType: 'FEEDING',
            dueAt: _now,
            repeatRule: 'DAILY',
          ),
        ]);
  }

  @override
  Future<DataState<List<PetCareReminderCompletion>>> fetchCompletions(
    int petId, {
    required DateTime from,
    required DateTime to,
  }) async {
    return const DataSuccess(<PetCareReminderCompletion>[]);
  }

  @override
  Future<DataState<PetCareReminderCompletion>> completeReminder({
    required PetCareReminder reminder,
    DateTime? completedAt,
    String? notes,
  }) async {
    final completed = completedAt ?? _now;
    return DataSuccess(
      PetCareReminderCompletion(
        id: 1,
        reminderId: reminder.id!,
        petId: reminder.petId,
        completedOn: completed,
        completedAt: completed,
        notes: notes,
      ),
    );
  }

  @override
  Future<DataState<PetProfile>> createPet(PetProfile pet) async {
    return DataSuccess(pet.copyWith(id: 3));
  }

  @override
  Future<DataState<PetProfile>> updatePet(PetProfile pet) async {
    return DataSuccess(pet);
  }

  @override
  Future<DataState<void>> deletePet(int petId) async {
    return const DataSuccess(null);
  }

  @override
  Future<DataState<PetWeightLog>> saveWeightLog(PetWeightLog log) async {
    return DataSuccess(log);
  }

  @override
  Future<DataState<void>> deleteWeightLog(int logId) async {
    return const DataSuccess(null);
  }

  @override
  Future<DataState<PetHealthRecord>> saveHealthRecord(
    PetHealthRecord record,
  ) async {
    return DataSuccess(record);
  }

  @override
  Future<DataState<PetHealthRecord>> resolveHealthRecord(int recordId) async {
    return DataSuccess(
      PetHealthRecord(
        id: recordId,
        petId: 1,
        recordType: 'CONDITION',
        title: 'Resolved',
        occurredAt: _now,
        resolvedAt: _now,
      ),
    );
  }

  @override
  Future<DataState<void>> deleteHealthRecord(int recordId) async {
    return const DataSuccess(null);
  }

  @override
  Future<DataState<PetCareReminder>> saveCareReminder(
    PetCareReminder reminder,
  ) async {
    return DataSuccess(reminder);
  }
}
