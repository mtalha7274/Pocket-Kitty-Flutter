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
  bool _isFetchingAppUser = false;

  AuthChangeEvent? _lastProcessedEvent;

  AuthViewModel(this._authRepository) {
    _init();
  }

  User? get user => _user;
  AppUser? get appUser => _appUser;
  String? get errorMessage => _errorMessage;
  LoadingState get authLoadingState => _authLoadingState;
  bool get isLoading => _authLoadingState == LoadingState.fetching;

  String? formattedLocation(LocationType? locationType) {
    if (locationType == null || appUser?.location == null) return null;
    if (locationType == LocationType.city) {
      return "${appUser?.location?.city}, ${appUser?.location?.country}";
    } else if (locationType == LocationType.country) {
      return appUser?.location?.country;
    } else {
      return null;
    }
  }

  void _init() async {
    _authRepository.authStateChanges.listen((data) async {
      final AuthChangeEvent event = data.event;
      final Session? session = data.session;
      _user = session?.user;

      if (_lastProcessedEvent == event) return;
      _lastProcessedEvent = event;

      try {
        printLog('[AUTH] $event');
        switch (event) {
          case AuthChangeEvent.initialSession:
          case AuthChangeEvent.tokenRefreshed:
            await _loadAppUser();
            break;
          case AuthChangeEvent.signedIn:
          case AuthChangeEvent.userUpdated:
            await _createOrUpdateAppUser();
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
      onError: () => signOut(),
    );
  }

  Future<void> _fetchAppUser({
    required Future<DataState<AppUser>> Function() fetchUser,
    Function()? onError,
  }) async {
    if (_isFetchingAppUser) return;

    _isFetchingAppUser = true;
    _authLoadingState = LoadingState.fetching;
    notifyListeners();

    try {
      if (_user == null) {
        _appUser = null;
        _authLoadingState = LoadingState.fetched;
        notifyListeners();
        return;
      }

      final result = await fetchUser();
      if (result is DataSuccess) {
        final user = result.data;
        if (user?.accountStatus == AccountStatus.deleted) {
          _appUser = null;
          _deletedAccountPopupPending = true;
          _authLoadingState = LoadingState.fetched;
          await signOut();
        } else {
          _appUser = user;
          _authLoadingState = LoadingState.fetched;
        }
        notifyListeners();
      } else if (result is DataFailed) {
        _appUser = null;
        _authLoadingState = LoadingState.error;
        _errorMessage = result.error;
        onError?.call();
      }
    } finally {
      _isFetchingAppUser = false;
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

  bool _deletedAccountPopupPending = false;
  bool get deletedAccountPopupPending => _deletedAccountPopupPending;

  void clearDeletedAccountPopupPending() {
    _deletedAccountPopupPending = false;
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    final user = _appUser;
    if (user == null) return;
    _authRepository.updateUser(
        user.copyWith(accountStatus: AccountStatus.deleted));
    await signOut();
  }

  Future<void> updateAppUser(AppUser appUser) async {
    _appUser = appUser;
    notifyListeners();

    _authRepository.updateUser(appUser);
  }
}
