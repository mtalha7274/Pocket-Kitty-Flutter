import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/view_constants.dart';
import '../utils/helpers.dart';

class SupabaseAuthService {
  final SupabaseClient _supabase;

  SupabaseAuthService(this._supabase);

  User? get currentUser => _supabase.auth.currentUser;

  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  Future<AuthResponse> signInWithGoogle() async {
    try {
      final GoogleSignInAccount googleUser =
          await GoogleSignIn.instance.authenticate(
        scopeHint: ['email', 'profile'],
      );

      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        throw 'No ID Token found.';
      }

      String? accessToken;
      try {
        final GoogleSignInClientAuthorization clientAuth = await googleUser
            .authorizationClient
            .authorizeScopes(['email', 'profile']);
        accessToken = clientAuth.accessToken;
      } catch (e) {
        printLog('Failed to get access token: $e');
      }

      return await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );
    } catch (e) {
      printLog('Google Sign In Error: $e');
      throw ViewConstants.googleSignInError;
    }
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
    await GoogleSignIn.instance.signOut();
  }
}
