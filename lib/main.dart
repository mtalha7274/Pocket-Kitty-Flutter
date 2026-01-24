import 'dart:ui';

import 'package:camera/camera.dart';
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

import 'config/config.dart';
import 'config/router/app_router.dart';
import 'config/router/app_routes.dart';
import 'config/languages/language_config.dart';
import 'core/constants/app_assets.dart';
import 'core/constants/app_constants.dart';
import 'core/utils/device_orientation.dart';
import 'injection_container.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/providers/language_provider.dart';
import 'viewmodels/providers/info_provider.dart';
import 'viewmodels/providers/theme_provider.dart';
import 'views/splash.dart';
import 'views/home.dart';
import 'views/tasks_screen.dart';
import 'views/search.dart';
import 'views/settings.dart';
import 'core/utils/helpers.dart';

final navigatorKey = GlobalKey<NavigatorState>();
late List<CameraDescription> cameras;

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

    if (Config.debug) return;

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
    final supabaseAnonKey = AppConstants.supabaseAnonKey;
    if (supabaseUrl == null || supabaseAnonKey == null) return;

    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      debug: Config.debug,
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
  await initializeGoogleSignIn();

  await initializeDependencies();
  await switchToPortraitMode();
  await Future.delayed(const Duration(milliseconds: 200));
  try {
    cameras = await availableCameras();
  } catch (e) {
    printLog('Camera initialization failed: $e');
    cameras = [];
  }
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
  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: Config.debug,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      color: themeProvider.baseTheme.primary,
      theme: themeProvider.baseTheme.themeData,
      initialRoute: AppRoutes.splash.path,
      onGenerateRoute: AppRouter.generateRoute,
      routes: {
        AppRoutes.splash.path: (context) => const Splash(),
        AppRoutes.home.path: (context) => const Home(),
        AppRoutes.tasksScreen.path: (context) => const TasksScreen(),
        AppRoutes.search.path: (context) => const Search(),
        AppRoutes.settings.path: (context) => const Settings(),
      },
    );
  }
}
