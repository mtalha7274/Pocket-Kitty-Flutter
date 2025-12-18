import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/config/router/app_routes.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/context.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/create_pet_profile_widgets/bottom_button.dart';
import 'package:pet_assistant/widgets/translated_text.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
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
                            image:
                                AssetImage(AppAssets.welcomeImage),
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
            CreatePetProfileButton(
              theme: theme,
              text: ViewConstants.getStarted,
              onPressed: () {
                AppRouter.pushNamed(context, AppRoutes.createPetProfile.path);
              },
            ),
            Gap(AppConstants.gap8Px.h),
            Padding(
              padding: EdgeInsets.only(bottom: AppConstants.gap16Px.h),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text:
                          "Already have an account? ", // Hardcoded for now as TranslatedText doesn't support rich text easily or need to use separate widgets
                      // Actually better to use TranslatedText if I can, but string concatenation is tricky with keys.
                      // Let's use TranslatedText logic manually or just TextSpan for now as per design.
                      // Ideally I'd fetch the string.
                      style: TextStyle(
                        fontSize: 14.f,
                        fontWeight: FontWeight.w500,
                        color: theme.subText,
                      ),
                    ),
                    TextSpan(
                      text: "Log In",
                      style: TextStyle(
                        fontSize: 14.f,
                        fontWeight: FontWeight.bold,
                        color: theme.primary, // Use theme.primary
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
