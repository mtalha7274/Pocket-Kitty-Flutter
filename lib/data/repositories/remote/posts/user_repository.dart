import 'package:easy_localization/easy_localization.dart';
import 'package:pet_assistant/main.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/view_constants.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../models/post_models.dart';
import '../../../../viewmodels/auth_view_model.dart';

class UserProfileData {
  final String? bio;
  final String location;
  final DateTime? joinedAt;

  const UserProfileData({
    this.bio,
    required this.location,
    this.joinedAt,
  });
}

class UserRepository {
  final SupabaseClient _supabase;

  UserRepository(this._supabase);

  int? get _userId {
    final appUser = navigatorKey.currentContext?.read<AuthViewModel>().appUser;
    return appUser?.id;
  }

  Future<DataState<UserProfileData>> getUserProfile(int userId) async {
    return await ErrorHandler.onNetworkRequest<UserProfileData>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.usersTable)
            .select('bio, created_at, locations(city, countries(country))')
            .eq('id', userId)
            .single();

        final json = response;
        final bio = json['bio'] as String?;
        final createdAt = json['created_at'] != null
            ? DateTime.parse(json['created_at'] as String)
            : null;
        final locations = json['locations'];
        String location = '';
        if (locations != null && locations is Map<String, dynamic>) {
          final city = locations['city'] as String? ?? '';
          final countries = locations['countries'];
          final country = countries is Map<String, dynamic>
              ? (countries['country'] as String? ?? '')
              : '';
          location = [city, country].where((s) => s.isNotEmpty).join(', ');
        }
        return UserProfileData(
          bio: bio,
          location: location,
          joinedAt: createdAt,
        );
      },
    );
  }

  Future<DataState<void>> blockUser(int userId) async {
    final currentUserId = _userId;
    if (currentUserId == null) {
      return DataFailed(ViewConstants.userNotFound.tr());
    }

    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase.from(AppConstants.blockedUsersTable).insert({
          'blocker_user_id': currentUserId,
          'blocked_user_id': userId,
        });
      },
    );
  }

  Future<DataState<void>> reportUser(ReportUserRequest request) async {
    final currentUserId = _userId;
    if (currentUserId == null) {
      return DataFailed(ViewConstants.userNotFound.tr());
    }

    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        final payload = {
          ...request.toJson(reporterUserId: currentUserId),
          'created_at': DateTime.now().toUtc().toIso8601String(),
        };
        await _supabase.from(AppConstants.userReportsTable).upsert(
              payload,
              onConflict: 'reporter_user_id,reported_user_id',
            );
      },
    );
  }
}
