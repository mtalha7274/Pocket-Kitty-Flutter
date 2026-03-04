import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../core/services/supabase_auth_service.dart';
import '../../../../models/auth_models.dart';

class CreateOrUpdateUserResult {
  final AppUser appUser;
  final bool isNewUser;

  const CreateOrUpdateUserResult({
    required this.appUser,
    required this.isNewUser,
  });
}

class AuthRepository {
  final SupabaseAuthService _authService;
  final SupabaseClient _supabase;

  AuthRepository(this._authService, this._supabase);

  User? get currentUser => _authService.currentUser;

  Stream<AuthState> get authStateChanges => _authService.authStateChanges;

  Future<DataState<AppUser>> getUserByAuthId(String authId) async {
    return await ErrorHandler.onNetworkRequest<AppUser>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.usersTable)
            .select('*, locations(*, countries(*))')
            .eq('auth_id', authId)
            .single();
        return AppUser.fromJson(response);
      },
    );
  }

  Future<DataState<AuthResponse>> signInWithGoogle() async {
    return await ErrorHandler.onNetworkRequest<AuthResponse>(
        fetch: () async => await _authService.signInWithGoogle());
  }

  Future<DataState<void>> signOut() async {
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

  Future<DataState<CreateOrUpdateUserResult>> createOrUpdateUser(
      User authUser) async {
    final existingUserResult = await getUserByAuthId(authUser.id);
    final userExists = existingUserResult is DataSuccess;
    final isFirstAuthSignIn = _isFirstAuthSignIn(authUser);

    final name = authUser.userMetadata?['full_name'] ??
        authUser.userMetadata?['name'] ??
        authUser.email?.split('@').first ??
        'User';
    final email = authUser.email ?? '';
    final photoUrl = authUser.userMetadata?['avatar_url'] ??
        authUser.userMetadata?['picture'];
    final now = DateTime.now();

    AppUser appUser;
    if (userExists) {
      appUser = existingUserResult.data!.copyWith(
        email: email,
        lastActiveAt: now,
      );
    } else {
      appUser = AppUser(
        authId: authUser.id,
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
        return DataSuccess(CreateOrUpdateUserResult(
          appUser: updateResult.data!,
          isNewUser: isFirstAuthSignIn,
        ));
      }

      return DataFailed(updateResult.error ?? ViewConstants.failedToUpdateUser);
    } else {
      return await ErrorHandler.onNetworkRequest<CreateOrUpdateUserResult>(
        fetch: () async {
          final response = await _supabase
              .from(AppConstants.usersTable)
              .upsert(userData, onConflict: 'auth_id')
              .select('*, locations(*, countries(*))')
              .single();
          final user = AppUser.fromJson(response);
          return CreateOrUpdateUserResult(appUser: user, isNewUser: true);
        },
      );
    }
  }

  bool _isFirstAuthSignIn(User authUser) {
    final createdAt = DateTime.tryParse(authUser.createdAt);
    final lastSignInAtValue = authUser.lastSignInAt;
    if (lastSignInAtValue == null) return true;

    final lastSignInAt = DateTime.tryParse(lastSignInAtValue);

    if (createdAt == null || lastSignInAt == null) return false;

    final difference = createdAt.difference(lastSignInAt).inSeconds.abs();
    return difference <= 300;
  }
}
