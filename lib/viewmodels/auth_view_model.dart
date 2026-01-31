import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/helpers.dart';
import '../core/resources/data_state.dart';
import '../data/repositories/remote/auth/auth_repository.dart';
import '../models/auth_models.dart';

enum AuthLoadingState {
  fetching,
  fetched,
  error,
}

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  User? _user;
  AppUser? _appUser;
  String? _errorMessage;
  AuthLoadingState _authLoadingState = AuthLoadingState.fetching;

  bool _isProcessingEvent = false;

  AuthViewModel(this._authRepository) {
    _init();
  }

  User? get user => _user;
  AppUser? get appUser => _appUser;
  String? get errorMessage => _errorMessage;
  AuthLoadingState get authLoadingState => _authLoadingState;
  bool get isLoading => _authLoadingState == AuthLoadingState.fetching;

  void _init() async {
    _authLoadingState = AuthLoadingState.fetching;
    notifyListeners();

    _user = _authRepository.currentUser;
    if (_user != null) {
      await _loadAppUser();
    } else {
      _authLoadingState = AuthLoadingState.fetched;
      notifyListeners();
    }

    _authRepository.authStateChanges.listen((data) async {
      if (_isProcessingEvent) return;
      _isProcessingEvent = true;

      try {
        final AuthChangeEvent event = data.event;
        final Session? session = data.session;
        _user = session?.user;

        printLog('[AUTH] $event');
        switch (event) {
          case AuthChangeEvent.initialSession:
          case AuthChangeEvent.signedIn:
          case AuthChangeEvent.userUpdated:
            _authLoadingState = AuthLoadingState.fetching;
            notifyListeners();
            await _loadAppUser();
            break;
          case AuthChangeEvent.tokenRefreshed:
            break;
          case AuthChangeEvent.signedOut:
            _user = null;
            _appUser = null;
            _authLoadingState = AuthLoadingState.fetched;
            break;
          default:
            break;
        }

        notifyListeners();
      } finally {
        _isProcessingEvent = false;
      }
    });
  }

  Future<void> _loadAppUser() async {
    if (_user == null) {
      _appUser = null;
      _authLoadingState = AuthLoadingState.fetched;
      return;
    }

    final result = await _authRepository.getUserByAuthId(_user!.id);
    if (result is DataSuccess) {
      _appUser = result.data;
      _authLoadingState = AuthLoadingState.fetched;
    } else if (result is DataFailed) {
      _appUser = null;
      _authLoadingState = AuthLoadingState.error;
      _errorMessage = result.error;
    }
  }

  Future<void> signInWithGoogle() async {
    _errorMessage = null;
    _authLoadingState = AuthLoadingState.fetching;
    notifyListeners();

    final result = await _authRepository.signInWithGoogle();
    if (result is DataFailed) {
      _errorMessage = result.error;
      _authLoadingState = AuthLoadingState.error;
    } else {
      _errorMessage = null;
      _authLoadingState = AuthLoadingState.fetched;
    }

    notifyListeners();
  }

  Future<void> signOut() async {
    await _authRepository.signOut();
  }
}
