import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/router/app_router.dart';
import '../config/router/app_routes.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_assets.dart';
import '../core/constants/view_constants.dart';
import '../core/extensions/double.dart';
import '../core/extensions/int.dart';
import '../viewmodels/providers/theme_provider.dart';
import '../widgets/translated_text.dart';

class Splash extends StatefulWidget {
  const Splash({super.key});

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) {
        AppRouter.pushReplacementNamed(context, AppRoutes.welcome.path);
      }
    });
  }

  late final theme = context.read<ThemeProvider>().baseTheme;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: theme.primary,
      body: SizedBox(
        height: double.infinity,
        width: double.infinity,
        child: Padding(
          padding: EdgeInsets.all(AppConstants.gap24Px.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(40),
                child: Image.asset(
                  AppAssets.splashIcon,
                  height: 128.d,
                  width: 128.d,
                  fit: BoxFit.cover,
                ),
              ),
              SizedBox(height: AppConstants.gap24Px.h),
              TranslatedText(
                ViewConstants.appTitle,
                style: theme.themeData.textTheme.headlineLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 30.f,
                  letterSpacing: -0.025 * 30,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
