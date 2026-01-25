import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/router/app_router.dart';
import '../config/router/app_routes.dart';
import '../core/resources/data_state.dart';
import '../data/repositories/remote/auth/auth_repository.dart';
import '../main.dart';
import '../models/auth_models.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  User? _user;
  AppUser? _appUser;
  String? _errorMessage;

  AuthViewModel(this._authRepository) {
    _init();
  }

  User? get user => _user;
  AppUser? get appUser => _appUser;
  String? get errorMessage => _errorMessage;

  void _init() {
    _user = _authRepository.currentUser;
    if (_user != null) {
      _loadAppUser(_user!.id);
    }
    _authRepository.authStateChanges.listen((data) {
      final AuthChangeEvent event = data.event;
      final Session? session = data.session;
      _user = session?.user;

      switch (event) {
        case AuthChangeEvent.initialSession:
        case AuthChangeEvent.signedIn ||
              AuthChangeEvent.userUpdated ||
              AuthChangeEvent.tokenRefreshed:
          _handleUserUpdateOrTokenRefresh(session);
          break;
        case AuthChangeEvent.signedOut:
          _user = null;
          _appUser = null;
          break;
        default:
          break;
      }
      notifyListeners();
    });
  }

  Future<void> _loadAppUser(String authId) async {
    final result = await _authRepository.getUserByAuthId(authId);
    if (result is DataSuccess) {
      _appUser = result.data;
      notifyListeners();
    }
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

  void _handleUserUpdateOrTokenRefresh(Session? session) {
    _user = session?.user;
    if (_user != null) {
      _loadAppUser(_user!.id);
      _navigateToHome();
    }
  }

  void _navigateToHome() {
    final context = navigatorKey.currentContext;
    if (context != null) {
      AppRouter.pushNamedAndRemoveUntil(
        context,
        AppRoutes.home.path,
        predicate: (route) => false,
      );
    }
  }
}
