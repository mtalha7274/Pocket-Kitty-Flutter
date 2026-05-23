import 'package:easy_localization/easy_localization.dart';
import 'package:pet_assistant/main.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/view_constants.dart';
import '../../../core/resources/data_state.dart';
import '../../../core/resources/error_handler.dart';
import '../../../models/pet_health_models.dart';
import '../../../viewmodels/auth_view_model.dart';

abstract class PetHealthRepository {
  Future<DataState<List<PetProfile>>> fetchPets();

  Future<DataState<PetProfile>> createPet(PetProfile pet);

  Future<DataState<PetProfile>> updatePet(PetProfile pet);

  Future<DataState<void>> deletePet(int petId);

  Future<DataState<List<PetWeightLog>>> fetchWeightLogs(
    int petId, {
    int limit = 120,
  });

  Future<DataState<PetWeightLog>> saveWeightLog(PetWeightLog log);

  Future<DataState<void>> deleteWeightLog(int logId);

  Future<DataState<List<PetHealthRecord>>> fetchHealthRecords(
    int petId, {
    int limit = 60,
  });

  Future<DataState<PetHealthRecord>> saveHealthRecord(PetHealthRecord record);

  Future<DataState<PetHealthRecord>> resolveHealthRecord(int recordId);

  Future<DataState<void>> deleteHealthRecord(int recordId);

  Future<DataState<List<PetCareReminder>>> fetchCareReminders(int petId);

  Future<DataState<PetCareReminder>> saveCareReminder(
    PetCareReminder reminder,
  );

  Future<DataState<List<PetCareReminderCompletion>>> fetchCompletions(
    int petId, {
    required DateTime from,
    required DateTime to,
  });

  Future<DataState<PetCareReminderCompletion>> completeReminder({
    required PetCareReminder reminder,
    DateTime? completedAt,
    String? notes,
  });
}

class SupabasePetHealthRepository implements PetHealthRepository {
  final SupabaseClient _supabase;

  SupabasePetHealthRepository(this._supabase);

  int? get _currentUserId {
    final appUser = navigatorKey.currentContext?.read<AuthViewModel>().appUser;
    return appUser?.id;
  }

  @override
  Future<DataState<List<PetProfile>>> fetchPets() async {
    final userId = _currentUserId;
    if (userId == null) return DataFailed(ViewConstants.userNotFound.tr());

    return await ErrorHandler.onNetworkRequest<List<PetProfile>>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.petsTable)
            .select()
            .eq('owner_user_id', userId)
            .order('created_at');

        return (response as List)
            .map((json) => PetProfile.fromJson(json as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<DataState<PetProfile>> createPet(PetProfile pet) async {
    final userId = _currentUserId;
    if (userId == null) return DataFailed(ViewConstants.userNotFound.tr());

    return await ErrorHandler.onNetworkRequest<PetProfile>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.petsTable)
            .insert(pet.toJson(ownerId: userId))
            .select()
            .single();
        return PetProfile.fromJson(response);
      },
    );
  }

  @override
  Future<DataState<PetProfile>> updatePet(PetProfile pet) async {
    final petId = pet.id;
    if (petId == null) {
      return const DataFailed(ViewConstants.somethingWentWrong);
    }

    return await ErrorHandler.onNetworkRequest<PetProfile>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.petsTable)
            .update(pet.toJson())
            .eq('id', petId)
            .select()
            .single();
        return PetProfile.fromJson(response);
      },
    );
  }

  @override
  Future<DataState<void>> deletePet(int petId) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase.from(AppConstants.petsTable).delete().eq('id', petId);
      },
    );
  }

  @override
  Future<DataState<List<PetWeightLog>>> fetchWeightLogs(
    int petId, {
    int limit = 120,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<PetWeightLog>>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.petWeightLogsTable)
            .select()
            .eq('pet_id', petId)
            .order('logged_at', ascending: false)
            .limit(limit);

        return (response as List)
            .map((json) => PetWeightLog.fromJson(json as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<DataState<PetWeightLog>> saveWeightLog(PetWeightLog log) async {
    return await ErrorHandler.onNetworkRequest<PetWeightLog>(
      fetch: () async {
        final query = _supabase.from(AppConstants.petWeightLogsTable);
        final response = log.id == null
            ? await query.insert(log.toJson()).select().single()
            : await query
                .update(log.toJson())
                .eq('id', log.id!)
                .select()
                .single();
        return PetWeightLog.fromJson(response);
      },
    );
  }

  @override
  Future<DataState<void>> deleteWeightLog(int logId) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase
            .from(AppConstants.petWeightLogsTable)
            .delete()
            .eq('id', logId);
      },
    );
  }

  @override
  Future<DataState<List<PetHealthRecord>>> fetchHealthRecords(
    int petId, {
    int limit = 60,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<PetHealthRecord>>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.petHealthRecordsTable)
            .select()
            .eq('pet_id', petId)
            .order('occurred_at', ascending: false)
            .limit(limit);

        return (response as List)
            .map((json) =>
                PetHealthRecord.fromJson(json as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<DataState<PetHealthRecord>> saveHealthRecord(
    PetHealthRecord record,
  ) async {
    return await ErrorHandler.onNetworkRequest<PetHealthRecord>(
      fetch: () async {
        final query = _supabase.from(AppConstants.petHealthRecordsTable);
        final response = record.id == null
            ? await query.insert(record.toJson()).select().single()
            : await query
                .update(record.toJson())
                .eq('id', record.id!)
                .select()
                .single();
        return PetHealthRecord.fromJson(response);
      },
    );
  }

  @override
  Future<DataState<PetHealthRecord>> resolveHealthRecord(int recordId) async {
    return await ErrorHandler.onNetworkRequest<PetHealthRecord>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.petHealthRecordsTable)
            .update({'resolved_at': DateTime.now().toUtc().toIso8601String()})
            .eq('id', recordId)
            .select()
            .single();
        return PetHealthRecord.fromJson(response);
      },
    );
  }

  @override
  Future<DataState<void>> deleteHealthRecord(int recordId) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase
            .from(AppConstants.petHealthRecordsTable)
            .delete()
            .eq('id', recordId);
      },
    );
  }

  @override
  Future<DataState<List<PetCareReminder>>> fetchCareReminders(
    int petId,
  ) async {
    return await ErrorHandler.onNetworkRequest<List<PetCareReminder>>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.petCareRemindersTable)
            .select()
            .eq('pet_id', petId)
            .eq('is_active', true)
            .order('due_at');

        return (response as List)
            .map((json) =>
                PetCareReminder.fromJson(json as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<DataState<PetCareReminder>> saveCareReminder(
    PetCareReminder reminder,
  ) async {
    return await ErrorHandler.onNetworkRequest<PetCareReminder>(
      fetch: () async {
        final query = _supabase.from(AppConstants.petCareRemindersTable);
        final response = reminder.id == null
            ? await query.insert(reminder.toJson()).select().single()
            : await query
                .update(reminder.toJson())
                .eq('id', reminder.id!)
                .select()
                .single();
        return PetCareReminder.fromJson(response);
      },
    );
  }

  @override
  Future<DataState<List<PetCareReminderCompletion>>> fetchCompletions(
    int petId, {
    required DateTime from,
    required DateTime to,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<PetCareReminderCompletion>>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.petCareReminderCompletionsTable)
            .select()
            .eq('pet_id', petId)
            .gte('completed_on', _dateOnly(from))
            .lte('completed_on', _dateOnly(to));

        return (response as List)
            .map((json) => PetCareReminderCompletion.fromJson(
                json as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<DataState<PetCareReminderCompletion>> completeReminder({
    required PetCareReminder reminder,
    DateTime? completedAt,
    String? notes,
  }) async {
    final reminderId = reminder.id;
    if (reminderId == null) {
      return const DataFailed(ViewConstants.somethingWentWrong);
    }

    final now = completedAt ?? DateTime.now();
    final completion = PetCareReminderCompletion(
      reminderId: reminderId,
      petId: reminder.petId,
      completedOn: now,
      completedAt: now,
      notes: notes,
    );

    return await ErrorHandler.onNetworkRequest<PetCareReminderCompletion>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.petCareReminderCompletionsTable)
            .upsert(
              completion.toJson(),
              onConflict: 'reminder_id,completed_on',
            )
            .select()
            .single();
        return PetCareReminderCompletion.fromJson(response);
      },
    );
  }

  String _dateOnly(DateTime date) {
    final utc = DateTime.utc(date.year, date.month, date.day);
    return utc.toIso8601String().split('T').first;
  }
}
