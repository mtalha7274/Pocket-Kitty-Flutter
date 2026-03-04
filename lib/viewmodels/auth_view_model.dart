import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/view_constants.dart';
import '../core/utils/enums.dart';
import '../core/utils/helpers.dart';
import '../core/constants/app_constants.dart';
import '../core/resources/data_state.dart';
import '../data/repositories/remote/auth/auth_repository.dart';
import '../data/repositories/remote/storage/storage_repository.dart';
import '../models/auth_models.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  final StorageRepository _storageRepository;
  User? _user;
  AppUser? _appUser;
  String? _errorMessage;
  LoadingState _authLoadingState = LoadingState.idle;
  bool _isFetchingAppUser = false;
  bool _shouldCompletePersonalDetails = false;

  AuthChangeEvent? _lastProcessedEvent;

  AuthViewModel(this._authRepository, this._storageRepository) {
    _init();
  }

  User? get user => _user;
  AppUser? get appUser => _appUser;
  String? get errorMessage => _errorMessage;
  LoadingState get authLoadingState => _authLoadingState;
  bool get isLoading => _authLoadingState == LoadingState.fetching;
  bool get shouldCompletePersonalDetails => _shouldCompletePersonalDetails;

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
            if (_user != null) {
              await _createOrUpdateAppUser();
            } else {
              await _loadAppUser();
            }
            break;
          case AuthChangeEvent.signedIn:
          case AuthChangeEvent.userUpdated:
            await _createOrUpdateAppUser();
            break;

          case AuthChangeEvent.signedOut:
            _user = null;
            _appUser = null;
            _shouldCompletePersonalDetails = false;
            _authLoadingState = LoadingState.fetched;
            _lastProcessedEvent = null;
            break;
          case AuthChangeEvent.tokenRefreshed:
            await _loadAppUser();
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

      final result = await _authRepository.createOrUpdateUser(_user!);
      if (result is DataSuccess) {
        final userData = result.data;
        final user = userData?.appUser;

        if (user?.accountStatus == AccountStatus.deleted) {
          _appUser = null;
          _deletedAccountPopupPending = true;
          _authLoadingState = LoadingState.fetched;
          await signOut();
        } else {
          _appUser = user;
          _shouldCompletePersonalDetails =
              _shouldCompletePersonalDetails || (userData?.isNewUser ?? false);
          _authLoadingState = LoadingState.fetched;
        }
        notifyListeners();
      } else if (result is DataFailed) {
        _appUser = null;
        _authLoadingState = LoadingState.error;
        _errorMessage = result.error;
        await signOut();
      }
    } finally {
      _isFetchingAppUser = false;
    }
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
    _shouldCompletePersonalDetails = false;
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
    _authRepository
        .updateUser(user.copyWith(accountStatus: AccountStatus.deleted));
    await signOut();
  }

  Future<void> updateAppUser(AppUser appUser) async {
    _appUser = appUser;
    notifyListeners();

    _authRepository.updateUser(appUser);
  }

  Future<DataState<AppUser>> completePersonalDetails({
    required String name,
    String? bio,
    String? photoPath,
  }) async {
    final existingUser = _appUser;
    if (existingUser == null) {
      return const DataFailed(ViewConstants.userNotFound);
    }

    final trimmedName = name.trim();

    String? photoUrl = existingUser.photoUrl;
    if (photoPath != null && photoPath.isNotEmpty) {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final imagePath = 'users/${existingUser.authId}/profile_$timestamp.webp';
      final uploadResult = await _storageRepository.uploadImage(
        bucket: AppConstants.communityStorageBucket,
        filePath: imagePath,
        file: File(photoPath),
      );

      if (uploadResult is DataFailed) {
        return DataFailed(
            uploadResult.error ?? ViewConstants.somethingWentWrong);
      }

      if (uploadResult is DataSuccess) {
        photoUrl = Supabase.instance.client.storage
            .from(AppConstants.communityStorageBucket)
            .getPublicUrl(uploadResult.data!);
      }
    }

    final trimmedBio = bio?.trim();
    final updatedUser = existingUser.copyWith(
      name: trimmedName,
      photoUrl: photoUrl,
      bio: (trimmedBio == null || trimmedBio.isEmpty)
          ? existingUser.bio
          : trimmedBio,
      lastActiveAt: DateTime.now(),
    );

    final updateResult = await _authRepository.updateUser(updatedUser);
    if (updateResult is DataSuccess) {
      _appUser = updateResult.data;
      _shouldCompletePersonalDetails = false;
      notifyListeners();
    }

    return updateResult;
  }
}
