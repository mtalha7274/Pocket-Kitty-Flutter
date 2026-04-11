import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/view_constants.dart';
import '../core/utils/enums.dart';
import '../core/utils/helpers.dart';
import '../core/utils/community_storage_paths.dart';
import '../core/constants/app_constants.dart';
import '../core/resources/data_state.dart';
import '../core/services/auth_session_store.dart';
import '../core/services/firebase_messaging_service.dart';
import '../data/repositories/local/auth/auth_repo_local.dart';
import '../data/repositories/remote/auth/auth_repository.dart';
import '../data/repositories/remote/storage/storage_repository.dart';
import '../models/auth_models.dart';
import '../services/cloudflare_storage_service.dart';

enum _SocialSignInProvider {
  google,
  apple,
}

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  final AuthRepoLocal _authRepoLocal;
  final StorageRepository _storageRepository;
  final AuthSessionStore _authSessionStore;
  AppUser? _appUser;
  String? _errorMessage;
  LoadingState _authLoadingState = LoadingState.idle;
  bool _isFetchingAppUser = false;
  bool _shouldCompletePersonalDetails = false;
  _SocialSignInProvider? _activeSocialSignInProvider;

  AuthChangeEvent? _lastProcessedEvent;
  final List<AuthChangeEvent> _authEventHistory = [];

  AuthViewModel(
    this._authRepository,
    this._authRepoLocal,
    this._storageRepository,
    this._authSessionStore,
  ) {
    _init();
  }

  AppUser? get appUser => _appUser;
  String? get errorMessage => _errorMessage;
  LoadingState get authLoadingState => _authLoadingState;
  bool get isLoading => _authLoadingState == LoadingState.fetching;
  bool get isGoogleSignInLoading =>
      isLoading && _activeSocialSignInProvider == _SocialSignInProvider.google;
  bool get isAppleSignInLoading =>
      isLoading && _activeSocialSignInProvider == _SocialSignInProvider.apple;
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
      final isFirstAuthEvent = _authEventHistory.isEmpty;
      _authEventHistory.add(event);
      _authSessionStore.updateSession(session);

      if (_lastProcessedEvent == event) return;
      _lastProcessedEvent = event;

      try {
        printLog('[AUTH] $event');
        switch (event) {
          case AuthChangeEvent.initialSession:
            await _loadAppUser();
            break;
          case AuthChangeEvent.signedIn:
          case AuthChangeEvent.userUpdated:
            await _createOrUpdateAppUser();
            break;
          case AuthChangeEvent.signedOut:
            _appUser = null;
            _shouldCompletePersonalDetails = false;
            _authLoadingState = LoadingState.fetched;
            _activeSocialSignInProvider = null;
            _lastProcessedEvent = null;
            _authEventHistory.clear();
            unawaited(_authRepoLocal.deleteUser());
            notifyListeners();
            break;
          case AuthChangeEvent.tokenRefreshed:
            if (isFirstAuthEvent) {
              await _loadAppUser();
            }
            break;
          default:
            break;
        }
      } catch (e) {
        printLog('[AUTH] Error: $e');
        _authLoadingState = LoadingState.error;
        _activeSocialSignInProvider = null;
        _errorMessage = ViewConstants.somethingWentWrong;
        notifyListeners();
      }
    });
  }

  FutureOr<void> _loadAppUser() async {
    final user = _authRepoLocal.getUser();
    if (user != null) {
      _appUser = user;
      _authLoadingState = LoadingState.fetched;
      notifyListeners();
      unawaited(_fetchAppUser(
        fetchUser: (user) => _authRepository.getUserByAuthId(user.id),
        silent: true,
      ));
      return;
    }

    await _fetchAppUser(
      fetchUser: (user) => _authRepository.getUserByAuthId(user.id),
    );
  }

  Future<void> _createOrUpdateAppUser() async {
    await _fetchAppUser(
      fetchUser: (user) => _authRepository.createOrUpdateUser(user),
      onError: () => signOut(),
    );
  }

  Future<void> _fetchAppUser({
    required Future<DataState<AppUserResult>> Function(User user) fetchUser,
    Function()? onError,
    bool silent = false,
  }) async {
    if (_isFetchingAppUser) return;

    _isFetchingAppUser = true;
    if (!silent) {
      _authLoadingState = LoadingState.fetching;
      notifyListeners();
    }

    try {
      final authUser = _authSessionStore.user;
      if (authUser == null) {
        _appUser = null;
        _authLoadingState = LoadingState.fetched;
        _activeSocialSignInProvider = null;
        notifyListeners();
        return;
      }

      final result = await fetchUser(authUser);
      if (result is DataSuccess) {
        final userData = result.data!;
        final user = userData.appUser;
        if (user.deletedAt != null) {
          _appUser = null;
          _deletedAccountPopupPending = true;
          _authLoadingState = LoadingState.fetched;
          _activeSocialSignInProvider = null;
          await signOut();
        } else {
          _appUser = user;
          if (!silent) _authLoadingState = LoadingState.fetched;
          _activeSocialSignInProvider = null;
          _shouldCompletePersonalDetails =
              _shouldCompletePersonalDetails || (userData.isNewUser);
          unawaited(_authRepoLocal.saveUser(user));
          unawaited(FirebaseMessagingService().saveDeviceToken());
        }
        notifyListeners();
      } else if (result is DataFailed) {
        if (!silent) {
          _appUser = null;
          _authLoadingState = LoadingState.error;
          _activeSocialSignInProvider = null;
          _errorMessage = result.error;
          onError?.call();
        }
      }
    } finally {
      _isFetchingAppUser = false;
    }
  }

  Future<void> signInWithGoogle() async {
    await _signInWithSocialProvider(
      provider: _SocialSignInProvider.google,
      signIn: _authRepository.signInWithGoogle,
    );
  }

  Future<void> signInWithApple() async {
    await _signInWithSocialProvider(
      provider: _SocialSignInProvider.apple,
      signIn: _authRepository.signInWithApple,
    );
  }

  Future<void> signOut() async {
    await _authRepository.signOut();
  }

  Future<void> _signInWithSocialProvider({
    required _SocialSignInProvider provider,
    required Future<DataState<void>> Function() signIn,
  }) async {
    if (isLoading) return;

    _errorMessage = null;
    _authLoadingState = LoadingState.fetching;
    _activeSocialSignInProvider = provider;
    notifyListeners();

    final result = await signIn();
    if (result is DataFailed) {
      _errorMessage = result.error;
      _authLoadingState = LoadingState.error;
      _activeSocialSignInProvider = null;
      notifyListeners();
    }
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
    _authRepository.updateUser(user.copyWith(deletedAt: DateTime.now()));
    await signOut();
  }

  Future<void> updateAppUser(AppUser appUser) async {
    _appUser = appUser;
    notifyListeners();

    final result = await _authRepository.updateUser(appUser);
    if (result is DataSuccess<AppUser> && result.data != null) {
      _appUser = result.data;
      unawaited(_authRepoLocal.saveUser(result.data!));
      notifyListeners();
    }
  }

  Future<DataState<AppUser>> completePersonalDetails({
    required String name,
    String? bio,
    String? photoPath,
    AppUserLocation? location,
  }) async {
    final existingUser = _appUser;
    final userId = existingUser?.id;
    if (existingUser == null || userId == null) {
      return const DataFailed(ViewConstants.userNotFound);
    }

    final trimmedName = name.trim();

    String? photoUrl = existingUser.photoUrl;
    if (photoPath != null && photoPath.isNotEmpty) {
      final cacheBuster = DateTime.now().millisecondsSinceEpoch;
      final imagePath = CommunityStoragePaths.userAvatar(
        userId: userId,
        sourcePath: photoPath,
      );
      final uploadResult = await _storageRepository.uploadImage(
        bucket: AppConstants.communityStorageBucket,
        filePath: imagePath,
        file: File(photoPath),
        contentType: _resolveImageContentType(photoPath),
        upsert: true,
      );

      if (uploadResult is DataFailed) {
        return DataFailed(
            uploadResult.error ?? ViewConstants.somethingWentWrong);
      }

      if (uploadResult is DataSuccess) {
        photoUrl = CloudflareStorageService.buildPublicUrl(
          bucket: AppConstants.communityStorageBucket,
          relativePath: uploadResult.data!,
        );
        photoUrl = '$photoUrl?v=$cacheBuster';
      }
    }

    final trimmedBio = bio?.trim();
    final updatedUser = existingUser.copyWith(
      name: trimmedName,
      photoUrl: photoUrl,
      bio: (trimmedBio == null || trimmedBio.isEmpty)
          ? existingUser.bio
          : trimmedBio,
      location: location ?? existingUser.location,
      lastActiveAt: DateTime.now(),
    );

    final updateResult = await _authRepository.updateUser(updatedUser);
    if (updateResult is DataSuccess) {
      _appUser = updateResult.data;
      _shouldCompletePersonalDetails = false;
      unawaited(_authRepoLocal.saveUser(updateResult.data!));
      notifyListeners();
    }

    return updateResult;
  }

  String _resolveImageContentType(String filePath) {
    switch (path.extension(filePath).toLowerCase()) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.gif':
        return 'image/gif';
      case '.webp':
        return 'image/webp';
      case '.heic':
        return 'image/heic';
      case '.heif':
        return 'image/heif';
      default:
        return 'image/webp';
    }
  }
}
