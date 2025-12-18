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

class CreatePetProfile extends StatefulWidget {
  const CreatePetProfile({super.key});

  @override
  State<CreatePetProfile> createState() => _CreatePetProfileState();
}

class _CreatePetProfileState extends State<CreatePetProfile> {
  final TextEditingController _nameController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _nameController.dispose();
    _focusNode.dispose();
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
                    CreatePetProfileProgressBar(theme: theme, currentStep: 1),
                    Gap(AppConstants.gap24Px.h),
                    SizedBox(
                      width: 320.w,
                      height: 320.h,
                      child: Image.asset(
                        AppAssets.dogIllustration,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Gap(AppConstants.gap24Px.h),
                    TranslatedText(
                      ViewConstants.whatsYourPetsName,
                      textAlign: TextAlign.center,
                      style: AppFonts.title(theme),
                    ),
                    Gap(AppConstants.gap8Px.h),
                    TranslatedText(
                      ViewConstants.petNameSubtitle,
                      textAlign: TextAlign.center,
                      style: AppFonts.subtitle(theme),
                    ),
                    Gap(AppConstants.gap24Px.h),
                    CreatePetProfileTextField(
                      controller: _nameController,
                      hintText: ViewConstants.petNameHint,
                      theme: theme,
                      focusNode: _focusNode,
                    ),
                  ],
                ),
              ),
            ),
            CreatePetProfileButton(
              theme: theme,
              text: ViewConstants.next,
              onPressed: () {
                AppRouter.pushNamed(
                    context, AppRoutes.createPetProfileStep2.path);
              },
            ),
          ],
        ),
      ),
    );
  }
}
