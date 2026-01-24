import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/services/supabase_auth_service.dart';

class AuthRepository {
  final SupabaseAuthService _authService;

  AuthRepository(this._authService);

  User? get currentUser => _authService.currentUser;

  Stream<AuthState> get authStateChanges => _authService.authStateChanges;

  Future<AuthResponse> signInWithGoogle() {
    return _authService.signInWithGoogle();
  }

  Future<void> signOut() {
    return _authService.signOut();
  }
}
