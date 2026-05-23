import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import '../../views/home.dart';
import 'package:provider/provider.dart';
import '../../config/router/app_router.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/view_constants.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/translated_text.dart';
import 'pet_name.dart';

class PetProfileCreated extends StatefulWidget {
  const PetProfileCreated({super.key});

  @override
  State<PetProfileCreated> createState() => _PetProfileCreatedState();
}

class _PetProfileCreatedState extends State<PetProfileCreated> {
  late final theme = context.read<ThemeProvider>().baseTheme;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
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
                    style: AppFonts.title,
                  ),
                  Gap(AppConstants.gap8Px.h),
                  TranslatedText(
                    ViewConstants.profileCreatedSuccessSubtitle,
                    textAlign: TextAlign.center,
                    style: AppFonts.subtitle,
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppConstants.gap16Px.w,
                vertical: AppConstants.gap16Px.h,
              ),
              child: Column(
                children: [
                  CustomButton(
                    text: ViewConstants.createAnotherProfile,
                    isSecondary: true,
                    onPressed: () {
                      AppRouter.pushAndRemoveUntil(
                        context,
                        const CreatePetProfile(),
                        predicate: (route) => false,
                      );
                    },
                  ),
                  Gap(AppConstants.gap16Px.h),
                  CustomButton(
                    text: ViewConstants.continueToDashboard,
                    onPressed: () {
                      AppRouter.pushAndRemoveUntil(
                        context,
                        const Home(),
                        predicate: (route) => false,
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
