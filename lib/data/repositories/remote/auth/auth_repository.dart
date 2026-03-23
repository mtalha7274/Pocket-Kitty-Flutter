import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../core/services/supabase_auth_service.dart';
import '../../../../core/utils/dummy_name_generator.dart';
import '../../../../models/auth_models.dart';

class AppUserResult {
  final AppUser appUser;
  final bool isNewUser;

  const AppUserResult({
    required this.appUser,
    required this.isNewUser,
  });
}

class AuthRepository {
  final SupabaseAuthService _authService;
  final SupabaseClient _supabase;
  SocialAuthProfile? _pendingSocialProfile;

  AuthRepository(this._authService, this._supabase);

  User? get currentUser => _authService.currentUser;

  Stream<AuthState> get authStateChanges => _authService.authStateChanges;

  Future<DataState<AppUserResult>> getUserByAuthId(String authId) async {
    return await ErrorHandler.onNetworkRequest<AppUserResult>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.usersTable)
            .select('*, locations(*, countries(*))')
            .eq('auth_id', authId)
            .single();
        return AppUserResult(
          appUser: AppUser.fromJson(response),
          isNewUser: false,
        );
      },
    );
  }

  Future<DataState<void>> signInWithGoogle() async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async => await _authService.signInWithGoogle(),
      timeout: null,
    );
  }

  Future<DataState<void>> signInWithApple() async {
    _pendingSocialProfile = null;
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        _pendingSocialProfile = await _authService.signInWithApple();
      },
      timeout: null,
    );
  }

  Future<DataState<void>> signOut() async {
    _pendingSocialProfile = null;
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async => await _authService.signOut(),
    );
  }

  Future<DataState<AppUser>> updateUser(AppUser appUser) async {
    return await ErrorHandler.onNetworkRequest<AppUser>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.usersTable)
            .update(appUser.toJson())
            .eq('auth_id', appUser.authId)
            .select('*, locations(*, countries(*))')
            .single();
        return AppUser.fromJson(response);
      },
    );
  }

  Future<DataState<AppUserResult>> createOrUpdateUser(User user) async {
    final pendingSocialProfile = _pendingSocialProfile;

    try {
      final existingUserResult = await getUserByAuthId(user.id);
      final userExists = existingUserResult is DataSuccess;

      final name = _resolveUserName(user, pendingSocialProfile);
      final email = user.email ?? pendingSocialProfile?.email;
      final photoUrl =
          user.userMetadata?['avatar_url'] ?? user.userMetadata?['picture'];
      final now = DateTime.now();

      AppUser appUser;
      if (userExists) {
        appUser = existingUserResult.data!.appUser.copyWith(
          email: email,
          lastActiveAt: now,
        );
      } else {
        appUser = AppUser(
          authId: user.id,
          name: name,
          email: email,
          photoUrl: photoUrl,
          createdAt: now,
          lastActiveAt: now,
        );
      }

      final userData = appUser.toJson();

      if (userExists) {
        final updateResult = await updateUser(appUser);
        if (updateResult is DataSuccess<AppUser>) {
          return DataSuccess(AppUserResult(
            appUser: updateResult.data!,
            isNewUser: false,
          ));
        }

        return DataFailed(
          updateResult.error ?? ViewConstants.failedToUpdateUser,
        );
      } else {
        return await ErrorHandler.onNetworkRequest<AppUserResult>(
          fetch: () async {
            final response = await _supabase
                .from(AppConstants.usersTable)
                .upsert(userData, onConflict: 'auth_id')
                .select('*, locations(*, countries(*))')
                .single();
            final user = AppUser.fromJson(response);
            return AppUserResult(
              appUser: user,
              isNewUser: true,
            );
          },
        );
      }
    } finally {
      _pendingSocialProfile = null;
    }
  }

  String _resolveUserName(User user, SocialAuthProfile? pendingSocialProfile) {
    return _normalizedString(user.userMetadata?['full_name']) ??
        _normalizedString(user.userMetadata?['name']) ??
        pendingSocialProfile?.fullName ??
        DummyNameGenerator.generate();
  }

  String? _normalizedString(dynamic value) {
    final trimmedValue = value?.toString().trim();
    if (trimmedValue == null || trimmedValue.isEmpty) {
      return null;
    }

    return trimmedValue;
  }
}
