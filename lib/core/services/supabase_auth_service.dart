import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/app_constants.dart';
import '../constants/view_constants.dart';
import '../resources/custom_exceptions.dart';

class SocialAuthProfile {
  final String? email;
  final String? fullName;

  const SocialAuthProfile({
    this.email,
    this.fullName,
  });

  bool get hasData =>
      (email != null && email!.isNotEmpty) ||
      (fullName != null && fullName!.isNotEmpty);
}

class SupabaseAuthService {
  final SupabaseClient _supabase;

  SupabaseAuthService(this._supabase);

  User? get currentUser => _supabase.auth.currentUser;

  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  Future<void> signInWithGoogle() async {
    try {
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw 'Google Sign In is not supported on this platform.';
      }

      final GoogleSignInAccount googleUser =
          await GoogleSignIn.instance.authenticate(
        scopeHint: ['email', 'profile'],
      );

      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        throw 'No ID Token found.';
      }

      await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
    } catch (e, s) {
      throw CustomException(
          type: CustomExceptionType.googleSignInError,
          message: ViewConstants.googleSignInError,
          error: e,
          stackTrace: s);
    }
  }

  Future<SocialAuthProfile?> signInWithApple() async {
    try {
      if (_supportsNativeAppleSignIn) {
        final rawNonce = _supabase.auth.generateRawNonce();
        final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();

        final credential = await SignInWithApple.getAppleIDCredential(
          scopes: const [
            AppleIDAuthorizationScopes.email,
            AppleIDAuthorizationScopes.fullName,
          ],
          nonce: hashedNonce,
        );

        final idToken = credential.identityToken;
        if (idToken == null) {
          throw const AuthException(
            'Could not find ID Token from generated credential.',
          );
        }

        await _supabase.auth.signInWithIdToken(
          provider: OAuthProvider.apple,
          idToken: idToken,
          nonce: rawNonce,
        );

        final fullName = _normalizeNullableString(
          [
            credential.givenName,
            credential.familyName,
          ].whereType<String>().map((part) => part.trim()).join(' '),
        );

        final profile = SocialAuthProfile(
          email: _normalizeNullableString(credential.email),
          fullName: fullName,
        );

        return profile.hasData ? profile : null;
      }

      if (_supportsAndroidAppleSignIn) {
        final didLaunch = await _supabase.auth.signInWithOAuth(
          OAuthProvider.apple,
          redirectTo: AppConstants.appleSignInRedirectUrl,
          authScreenLaunchMode: LaunchMode.externalApplication,
        );

        if (!didLaunch) {
          throw 'Failed to launch Apple Sign In.';
        }

        return null;
      }

      if (kIsWeb) {
        throw UnsupportedError(
          'Apple Sign In is not configured for web in this app.',
        );
      }

      throw UnsupportedError(
        'Apple Sign In is only supported on iOS, macOS, and Android.',
      );
    } catch (e, s) {
      throw CustomException(
        type: CustomExceptionType.appleSignInError,
        message: ViewConstants.appleSignInError,
        error: e,
        stackTrace: s,
      );
    }
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
    await GoogleSignIn.instance.signOut();
  }

  bool get _supportsNativeAppleSignIn =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  bool get _supportsAndroidAppleSignIn =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  String? _normalizeNullableString(String? value) {
    final trimmedValue = value?.trim();
    if (trimmedValue == null || trimmedValue.isEmpty) {
      return null;
    }

    return trimmedValue;
  }
}
