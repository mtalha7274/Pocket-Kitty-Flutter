import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/config/router/app_routes.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/widgets/create_pet_profile_widgets/bottom_button.dart';
import 'package:pet_assistant/widgets/create_pet_profile_widgets/custom_text_field.dart';
import 'package:pet_assistant/widgets/create_pet_profile_widgets/header.dart';
import 'package:pet_assistant/widgets/create_pet_profile_widgets/progress_bar.dart';
import '../../core/extensions/context.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/view_constants.dart';
import '../../widgets/translated_text.dart';

class CreatePetProfileBreed extends StatefulWidget {
  const CreatePetProfileBreed({super.key});

  @override
  State<CreatePetProfileBreed> createState() => _CreatePetProfileBreedState();
}

class _CreatePetProfileBreedState extends State<CreatePetProfileBreed> {
  final TextEditingController _breedController = TextEditingController();
  final FocusNode _breedFocusNode = FocusNode();

  @override
  void dispose() {
    _breedController.dispose();
    _breedFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CreatePetProfileHeader(theme: theme),
            Divider(height: 1.h, color: theme.dividerColor),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: AppConstants.gap20Px.w,
                  vertical: AppConstants.gap16Px.h,
                ),
                child: Column(
                  children: [
                    CreatePetProfileProgressBar(theme: theme, currentStep: 3),
                    Gap(AppConstants.gap24Px.h),
                    SizedBox(
                      width: 320.w,
                      height: 320.h,
                      child: Image.asset(
                        AppAssets.petBreedIllustration,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Gap(AppConstants.gap24Px.h),
                    TranslatedText(
                      ViewConstants.whatsYourPetsBreed,
                      textAlign: TextAlign.center,
                      style: AppFonts.title(theme),
                    ),
                    Gap(AppConstants.gap8Px.h),
                    TranslatedText(
                      ViewConstants.petBreedSubtitle,
                      textAlign: TextAlign.center,
                      style: AppFonts.subtitle(theme),
                    ),
                    Gap(AppConstants.gap24Px.h),
                    CreatePetProfileTextField(
                      controller: _breedController,
                      hintText: ViewConstants.petBreedHint,
                      theme: theme,
                      focusNode: _breedFocusNode,
                      onChanged: (value) {
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
            ),
            CreatePetProfileButton(
              theme: theme,
              text: ViewConstants.next,
              onPressed: _breedController.text.isNotEmpty
                  ? () {
                      AppRouter.pushNamed(
                          context, AppRoutes.createPetProfileStep4.path);
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
