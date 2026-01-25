import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/resources/data_state.dart';
import '../data/repositories/remote/auth/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  User? _user;
  String? _errorMessage;

  AuthViewModel(this._authRepository) {
    _init();
  }

  User? get user => _user;
  String? get errorMessage => _errorMessage;

  void _init() {
    _user = _authRepository.currentUser;
    _authRepository.authStateChanges.listen((data) {
      final AuthChangeEvent event = data.event;
      final Session? session = data.session;
      _user = session?.user;

      switch (event) {
        case AuthChangeEvent.initialSession:
        case AuthChangeEvent.signedIn:
        case AuthChangeEvent.userUpdated:
          _user = session?.user;
          break;
        case AuthChangeEvent.signedOut:
          _user = null;
          break;
        case AuthChangeEvent.tokenRefreshed:
          _user = session?.user;
          break;
        default:
          break;
      }
      notifyListeners();
    });
  }

  Future<void> signInWithGoogle() async {
    _errorMessage = null;

    final result = await _authRepository.signInWithGoogle();
    if (result is DataFailed) {
      _errorMessage = result.error;
    }
  }

  Future<void> signOut() async {
    await _authRepository.signOut();
  }
}
