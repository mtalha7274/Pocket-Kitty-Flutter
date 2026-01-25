import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../core/services/supabase_auth_service.dart';

class AuthRepository {
  final SupabaseAuthService _authService;

  AuthRepository(this._authService);

  User? get currentUser => _authService.currentUser;

  Stream<AuthState> get authStateChanges => _authService.authStateChanges;

  Future<DataState<AuthResponse>> signInWithGoogle() async {
    return await ErrorHandler.onNetworkRequest<AuthResponse>(
      fetch: () async => await _authService.signInWithGoogle(),
    );
  }

  Future<DataState<void>> signOut() async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async => await _authService.signOut(),
    );
  }
}
