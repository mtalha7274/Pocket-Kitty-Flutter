import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/config/router/app_routes.dart';
import '../../config/router/app_router.dart';
import 'package:pet_assistant/widgets/create_pet_profile_widgets/bottom_button.dart';
import '../../core/extensions/context.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/view_constants.dart';
import '../../widgets/translated_text.dart';

class PetProfileCreated extends StatelessWidget {
  const PetProfileCreated({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppConstants.gap20Px.w),
          child: Column(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 320.w,
                      height: 320.h,
                      child: Image.asset(
                        AppAssets.petProfileSuccessIllustration,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Gap(AppConstants.gap24Px.h),
                    TranslatedText(
                      ViewConstants.profileCreatedSuccessTitle,
                      textAlign: TextAlign.center,
                      style: AppFonts.title(theme),
                    ),
                    Gap(AppConstants.gap8Px.h),
                    TranslatedText(
                      ViewConstants.profileCreatedSuccessSubtitle,
                      textAlign: TextAlign.center,
                      style: AppFonts.subtitle(theme),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  CreatePetProfileButton(
                    theme: theme,
                    text: ViewConstants.continueToDashboard,
                    onPressed: () {
                      AppRouter.pushNamedAndRemoveUntil(
                        context,
                        AppRoutes.home.path,
                        predicate: (route) => false,
                      );
                    },
                  ),
                  CreatePetProfileButton(
                    theme: theme,
                    text: ViewConstants.createAnotherProfile,
                    isSecondary: true,
                    onPressed: () {
                      // TODO: Navigate to create profile start, or pop to start
                    },
                  ),
                  Gap(AppConstants.gap20Px.h),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
