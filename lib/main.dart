import 'dart:io';
import 'dart:ui';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization_loader/easy_localization_loader.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pet_assistant/firebase_options.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_config.dart';
import 'config/languages/language_config.dart';
import 'core/constants/app_assets.dart';
import 'core/constants/app_constants.dart';
import 'core/services/firebase_messaging_service.dart';
import 'core/utils/device_orientation.dart';
import 'injection_container.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/community_feed_view_model.dart';
import 'viewmodels/conversations_view_model.dart';
import 'viewmodels/create_pet_profile_view_model.dart';
import 'viewmodels/feed_video_controller.dart';
import 'viewmodels/messages_view_model.dart';
import 'viewmodels/notifications_view_model.dart';
import 'viewmodels/pet_health_view_model.dart';
import 'viewmodels/providers/language_provider.dart';
import 'viewmodels/providers/info_provider.dart';
import 'viewmodels/providers/theme_provider.dart';
import 'core/utils/helpers.dart';
import 'views/auth/auth_screen.dart';
import 'views/home.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> _loadEnv() async {
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    printLog(".env initialization failed: $e");
    rethrow;
  }
}

Future<void> initializeFirebase() async {
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);

    if (AppConfig.firebaseFunctionsEnvironment ==
        FirebaseFunctionsEnvironment.local) {
      final String address;
      if (Platform.isAndroid) {
        address = '10.0.2.2';
      } else {
        address = 'localhost';
      }
      FirebaseFunctions.instance.useFunctionsEmulator(address, 5001);
      return;
    }

    FlutterError.onError = (errorDetails) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (e) {
    printLog('Firebase initialization failed: $e');
  }
}

Future<void> initializeSupabase() async {
  try {
    final supabaseUrl = AppConstants.supabaseUrl;
    final supabasePublishableKey = AppConstants.supabasePublishableKey;
    if (supabaseUrl == null || supabasePublishableKey == null) return;

    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabasePublishableKey,
      debug: AppConfig.debug,
    );
  } catch (e) {
    printLog('Supabase initialization failed: $e');
  }
}

Future<void> initializeGoogleSignIn() async {
  try {
    await GoogleSignIn.instance.initialize();
  } catch (e) {
    printLog('Google Sign In initialization failed: $e');
  }
}

void main() async {
  await _loadEnv();
  WidgetsFlutterBinding.ensureInitialized();

  await initializeSupabase();
  await initializeFirebase();
  initializeGoogleSignIn();

  await initializeDependencies();
  FirebaseMessagingService().init();
  await switchToPortraitMode();

  try {
    await EasyLocalization.ensureInitialized();
    runApp(EasyLocalization(
        assetLoader: CsvAssetLoader(),
        path: AppAssets.translations,
        fallbackLocale: LanguageConfig.defaultLanguage.locale,
        supportedLocales: LanguageConfig.locales,
        child: const MainApp()));
  } catch (e) {
    printLog(e.toString());
  }
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(providers: [
      ChangeNotifierProvider<ThemeProvider>(create: (_) => sl()),
      ChangeNotifierProvider<LanguageProvider>(create: (_) => sl()),
      ChangeNotifierProvider<InfoProvider>(create: (_) => sl(), lazy: false),
      ChangeNotifierProvider<AuthViewModel>(create: (_) => sl()),
      ChangeNotifierProvider<CommunityFeedViewModel>(create: (_) => sl()),
      ChangeNotifierProvider<FeedVideoController>(create: (_) => sl()),
      ChangeNotifierProvider<ConversationsViewModel>(create: (_) => sl()),
      ChangeNotifierProvider<MessagesViewModel>(create: (_) => sl()),
      ChangeNotifierProvider<NotificationsViewModel>(create: (_) => sl()),
      ChangeNotifierProvider<PetHealthViewModel>(create: (_) => sl()),
      ChangeNotifierProvider<CreatePetProfileViewModel>(create: (_) => sl()),
    ], child: const BaseApp());
  }
}

class BaseApp extends StatefulWidget {
  const BaseApp({
    super.key,
  });

  @override
  State<BaseApp> createState() => _BaseAppState();
}

class _BaseAppState extends State<BaseApp> {
  late final AuthViewModel _authViewModel;
  late final ConversationsViewModel _conversationsViewModel;
  int? _activeUnreadPollingUserId;

  @override
  void initState() {
    super.initState();
    _authViewModel = context.read<AuthViewModel>();
    _conversationsViewModel = context.read<ConversationsViewModel>();
    _authViewModel.addListener(_handleAuthChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncUnreadPollingWithAuth();
    });
  }

  @override
  void dispose() {
    _authViewModel.removeListener(_handleAuthChanged);
    _conversationsViewModel.stopUnreadPolling();
    super.dispose();
  }

  void _handleAuthChanged() {
    _syncUnreadPollingWithAuth();
  }

  void _syncUnreadPollingWithAuth() {
    if (!mounted) {
      return;
    }

    final currentUserId = _authViewModel.appUser?.id;
    if (currentUserId == null) {
      if (_activeUnreadPollingUserId != null) {
        _activeUnreadPollingUserId = null;
        _conversationsViewModel.stopUnreadPolling();
      }
      return;
    }

    if (_activeUnreadPollingUserId == currentUserId) {
      return;
    }

    _activeUnreadPollingUserId = currentUserId;
    _conversationsViewModel.startUnreadPolling(currentUserId);
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final authViewModel = context.watch<AuthViewModel>();

    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: AppConfig.debug,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      color: themeProvider.baseTheme.primary,
      theme: themeProvider.baseTheme.themeData,
      home: authViewModel.appUser == null ? const AuthScreen() : const Home(),
    );
  }
}
