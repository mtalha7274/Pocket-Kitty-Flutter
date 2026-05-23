import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/app_constants.dart';
import 'core/services/firebase_remote_config.dart';
import 'core/services/auth_session_store.dart';
import 'data/managers/local/local_storage.dart';
import 'data/managers/local/shared_preference.dart';
import 'data/managers/remote/api_manager.dart';
import 'data/managers/remote/dio_api_manager.dart';
import 'data/repositories/local/auth/auth_repo_local.dart';
import 'data/repositories/local/language.dart';
import 'data/repositories/local/location/location_repo_local.dart';
import 'data/repositories/local/pet_health_json_repository.dart';
import 'data/repositories/local/posts/topics_local_repo.dart';
import 'data/repositories/local/theme.dart';
import 'data/repositories/remote/settings/country.dart';
import 'models/settings.dart';
import 'viewmodels/providers/language_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/services/supabase_auth_service.dart';
import 'data/repositories/remote/auth/auth_repository.dart';
import 'data/repositories/remote/chat_repository_remote.dart';
import 'data/repositories/remote/location/location_repository.dart';
import 'data/repositories/remote/notifications/notification_repository.dart';
import 'data/repositories/remote/posts/post_repository.dart';
import 'data/repositories/remote/post_topic/post_topics_repo.dart';
import 'data/repositories/remote/posts/user_repository.dart';
import 'data/repositories/remote/pet_health_repository.dart';
import 'data/repositories/remote/storage/storage_repository.dart';
import 'services/chat_polling_service.dart';
import 'services/cloudflare_storage_service.dart';
import 'services/notification_polling_service.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/community_feed_view_model.dart';
import 'viewmodels/conversations_view_model.dart';
import 'viewmodels/create_pet_profile_view_model.dart';
import 'viewmodels/create_post_view_model.dart';
import 'viewmodels/feed_video_controller.dart';
import 'viewmodels/location_search_view_model.dart';
import 'viewmodels/messages_view_model.dart';
import 'viewmodels/notifications_view_model.dart';
import 'viewmodels/pet_health_view_model.dart';
import 'viewmodels/providers/info_provider.dart';
import 'viewmodels/providers/theme_provider.dart';

final sl = GetIt.instance;

Future<void> initializeDependencies() async {
  // Initialize
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(sharedPreferences);

  final packageInfo = await PackageInfo.fromPlatform();
  sl.registerSingleton<PackageInfo>(packageInfo);

  DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
  final DeviceData deviceName = DeviceData(
      Platform.isAndroid
          ? (await deviceInfo.androidInfo).model
          : (await deviceInfo.iosInfo).utsname.machine,
      Platform.isAndroid
          ? (await deviceInfo.androidInfo).version.release
          : (await deviceInfo.iosInfo).systemVersion);
  sl.registerSingleton<DeviceData>(deviceName);

  final firebaseRemoteConfigService = FirebaseRemoteConfigService.instance;
  await firebaseRemoteConfigService.init();
  sl.registerSingleton<FirebaseRemoteConfigService>(
      firebaseRemoteConfigService);

  // Managers
  sl.registerSingleton<LocalStorageManager>(
      SharedPreferenceManager(sl<SharedPreferences>()));

  sl.registerSingleton<ApiManager>(DioApiManager(AppConstants.countryUrl),
      instanceName: AppConstants.countryUrl);

  // Repositories
  sl.registerSingleton<ThemeRepo>(ThemeRepo(sl<LocalStorageManager>()));
  sl.registerSingleton<LanguageRepo>(LanguageRepo(sl<LocalStorageManager>()));
  sl.registerSingleton<CountryRepo>(
      CountryRepo(sl<ApiManager>(instanceName: AppConstants.countryUrl)));
  sl.registerSingleton<AuthRepoLocal>(AuthRepoLocal(sl<LocalStorageManager>()));
  sl.registerSingleton<LocationRepoLocal>(
      LocationRepoLocal(sl<LocalStorageManager>()));
  sl.registerSingleton<TopicsLocalRepo>(
      TopicsLocalRepo(sl<LocalStorageManager>()));

  // Supabase & Auth
  sl.registerLazySingleton(() => Supabase.instance.client);
  sl.registerLazySingleton<AuthSessionStore>(() => AuthSessionStore());

  sl.registerLazySingleton<SupabaseAuthService>(
      () => SupabaseAuthService(sl()));
  sl.registerLazySingleton<AuthRepository>(() => AuthRepository(sl(), sl()));
  sl.registerLazySingleton<ChatRepositoryRemote>(
      () => ChatRepositoryRemote(sl()));
  sl.registerLazySingleton<ChatPollingService>(
      () => ChatPollingService(sl<ChatRepositoryRemote>()));
  sl.registerLazySingleton<CloudflareStorageService>(
      () => CloudflareStorageService(
            authSessionStore: sl<AuthSessionStore>(),
          ));
  sl.registerLazySingleton<PostRepository>(() => PostRepository(sl(), sl()));
  sl.registerLazySingleton<TopicsRemoteRepo>(() => TopicsRemoteRepo(sl()));
  sl.registerLazySingleton<UserRepository>(() => UserRepository(sl()));
  sl.registerLazySingleton<StorageRepository>(
      () => StorageRepository(sl<CloudflareStorageService>()));
  sl.registerLazySingleton<LocationRepository>(() => LocationRepository(sl()));
  sl.registerLazySingleton<NotificationRepository>(
      () => NotificationRepository(sl()));
  // Temporary local dummy DB. Swap this to SupabasePetHealthRepository(sl())
  // once the Supabase pet health tables are live.
  sl.registerLazySingleton<PetHealthRepository>(
      () => JsonPetHealthRepository());
  sl.registerLazySingleton<NotificationPollingService>(
      () => NotificationPollingService(sl<NotificationRepository>()));
  sl.registerLazySingleton<NotificationsViewModel>(() => NotificationsViewModel(
        sl<NotificationRepository>(),
        sl<NotificationPollingService>(),
      ));

  // Providers
  sl.registerFactory<ThemeProvider>(() => ThemeProvider(sl<ThemeRepo>()));
  sl.registerFactory<LanguageProvider>(
      () => LanguageProvider(sl<LanguageRepo>()));
  sl.registerFactory<InfoProvider>(
      () => InfoProvider(sl<CountryRepo>(), sl<LocalStorageManager>()));
  sl.registerFactory<AuthViewModel>(() => AuthViewModel(sl<AuthRepository>(),
      sl<AuthRepoLocal>(), sl<StorageRepository>(), sl<AuthSessionStore>()));
  sl.registerFactory<CommunityFeedViewModel>(() => CommunityFeedViewModel(
      sl<PostRepository>(),
      sl<UserRepository>(),
      sl<LocationRepoLocal>(),
      sl<TopicsLocalRepo>(),
      sl<TopicsRemoteRepo>()));
  sl.registerFactory<FeedVideoController>(() => FeedVideoController());
  sl.registerFactory<ConversationsViewModel>(() => ConversationsViewModel(
      sl<ChatRepositoryRemote>(), sl<ChatPollingService>()));
  sl.registerLazySingleton<CreatePostViewModel>(() => CreatePostViewModel(
        sl<PostRepository>(),
        sl<TopicsLocalRepo>(),
        sl<TopicsRemoteRepo>(),
      ));
  sl.registerFactory<LocationSearchViewModel>(() => LocationSearchViewModel(
      sl<LocationRepository>(), sl<LocalStorageManager>()));
  sl.registerFactory<MessagesViewModel>(() => MessagesViewModel(
      sl<ChatRepositoryRemote>(),
      sl<StorageRepository>(),
      sl<ChatPollingService>()));
  sl.registerFactory<PetHealthViewModel>(
      () => PetHealthViewModel(sl<PetHealthRepository>()));
  sl.registerFactory<CreatePetProfileViewModel>(
      () => CreatePetProfileViewModel());
}
