import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/view_constants.dart';
import '../core/utils/enums.dart';
import '../core/utils/helpers.dart';
import '../core/resources/data_state.dart';
import '../data/repositories/remote/auth/auth_repository.dart';
import '../models/auth_models.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  User? _user;
  AppUser? _appUser;
  String? _errorMessage;
  LoadingState _authLoadingState = LoadingState.idle;

  AuthChangeEvent? _lastProcessedEvent;

  AuthViewModel(this._authRepository) {
    _init();
  }

  User? get user => _user;
  AppUser? get appUser => _appUser;
  String? get errorMessage => _errorMessage;
  LoadingState get authLoadingState => _authLoadingState;
  bool get isLoading => _authLoadingState == LoadingState.fetching;

  void _init() async {
    await _loadAppUser();

    _authRepository.authStateChanges.listen((data) async {
      final AuthChangeEvent event = data.event;
      final Session? session = data.session;

      if (_lastProcessedEvent == event) return;

      try {
        _user = session?.user;

        printLog('[AUTH] $event');
        switch (event) {
          case AuthChangeEvent.initialSession:
            break;
          case AuthChangeEvent.signedIn:
          case AuthChangeEvent.userUpdated:
            await _createOrUpdateAppUser();
            break;
          case AuthChangeEvent.tokenRefreshed:
            break;
          case AuthChangeEvent.signedOut:
            _user = null;
            _appUser = null;
            _authLoadingState = LoadingState.fetched;
            _lastProcessedEvent = null;
            break;
          default:
            break;
        }

        _lastProcessedEvent = event;
      } catch (e) {
        printLog('[AUTH] Error: $e');
        _authLoadingState = LoadingState.error;
        _errorMessage = ViewConstants.somethingWentWrong;
        notifyListeners();
      }
    });
  }

  Future<void> _loadAppUser() async {
    await _fetchAppUser(
      fetchUser: () => _authRepository.getUserByAuthId(_user!.id),
    );
  }

  Future<void> _createOrUpdateAppUser() async {
    await _fetchAppUser(
      fetchUser: () => _authRepository.createOrUpdateUser(_user!),
    );
  }

  Future<void> _fetchAppUser({
    required Future<DataState<AppUser>> Function() fetchUser,
  }) async {
    _authLoadingState = LoadingState.fetching;
    notifyListeners();

    if (_user == null) {
      _appUser = null;
      _authLoadingState = LoadingState.fetched;
      notifyListeners();
      return;
    }

    final result = await fetchUser();
    if (result is DataSuccess) {
      _appUser = result.data;
      _authLoadingState = LoadingState.fetched;
      notifyListeners();
    } else if (result is DataFailed) {
      _appUser = null;
      _authLoadingState = LoadingState.error;
      _errorMessage = result.error;
      await signOut();
    }
  }

  Future<void> signInWithGoogle() async {
    _errorMessage = null;
    _authLoadingState = LoadingState.fetching;
    notifyListeners();

    final result = await _authRepository.signInWithGoogle();
    if (result is DataFailed) {
      _errorMessage = result.error;
      _authLoadingState = LoadingState.error;
    } else {
      _errorMessage = null;
      _authLoadingState = LoadingState.fetched;
    }

    notifyListeners();
  }

  Future<void> signOut() async {
    await _authRepository.signOut();
  }

  Future<void> updateAppUser(AppUser appUser) async {
    _appUser = appUser;
    notifyListeners();

    _authRepository.updateUser(appUser);
  }
}
