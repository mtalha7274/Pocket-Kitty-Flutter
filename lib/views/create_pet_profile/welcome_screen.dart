import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/config/router/app_routes.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/providers/theme_provider.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late final theme = context.read<ThemeProvider>().baseTheme;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Gap(64.h),
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppConstants.gap16Px.w),
                      child: Container(
                        height: 320.h,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          image: const DecorationImage(
                            image: AssetImage(AppAssets.welcomeImage),
                            fit: BoxFit.contain,
                          ),
                          borderRadius:
                              BorderRadius.circular(AppConstants.radius12Px),
                        ),
                      ),
                    ),
                    Gap(AppConstants.gap24Px.h),
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppConstants.gap16Px.w),
                      child: TranslatedText(
                        ViewConstants.welcomeTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 32.f,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                          color: theme.primaryText,
                        ),
                      ),
                    ),
                    Gap(AppConstants.gap12Px.h),
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppConstants.gap32Px.w),
                      child: TranslatedText(
                        "${ViewConstants.welcomeSubtitle1.tr()}, ${ViewConstants.welcomeSubtitle2.tr()}",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16.f,
                          fontWeight: FontWeight.normal,
                          height: 1.5,
                          color: theme.subText,
                        ),
                      ),
                    ),
                    Gap(AppConstants.gap32Px.h),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
              child: CustomButton(
                text: ViewConstants.getStarted,
                onPressed: () {
                  AppRouter.pushNamed(context, AppRoutes.createPetProfile.path);
                },
              ),
            ),
            Gap(AppConstants.gap8Px.h),
            Padding(
              padding: EdgeInsets.only(bottom: AppConstants.gap16Px.h),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: "${ViewConstants.alreadyHaveAccount.tr()} ",
                      style: TextStyle(
                        fontSize: 14.f,
                        fontWeight: FontWeight.w500,
                        color: theme.subText,
                      ),
                    ),
                    TextSpan(
                      text: ViewConstants.logIn,
                      style: TextStyle(
                        fontSize: 14.f,
                        fontWeight: FontWeight.bold,
                        color: theme.primary,
                      ),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () {
                          // TODO: Navigate to Login
                        },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
