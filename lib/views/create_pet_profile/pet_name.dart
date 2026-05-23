import 'package:flutter/material.dart';

import 'package:gap/gap.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'pet_species.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/create_pet_profile_widgets/progress_bar.dart';
import 'package:provider/provider.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/view_constants.dart';
import '../../core/utils/helpers.dart';
import '../../viewmodels/create_pet_profile_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_field.dart';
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
  void initState() {
    super.initState();
    _nameController.text = context.read<CreatePetProfileViewModel>().name;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  late final theme = context.read<ThemeProvider>().baseTheme;

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final barSize = 44.0;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(title: ViewConstants.createPetProfile),
            Expanded(
              child: KeyboardActions(
                config: keyboardActionbuildConfig(context, [_focusNode]),
                tapOutsideBehavior: TapOutsideBehavior.translucentDismiss,
                barSize: barSize,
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
                        style: AppFonts.title,
                      ),
                      Gap(AppConstants.gap8Px.h),
                      TranslatedText(
                        ViewConstants.petNameSubtitle,
                        textAlign: TextAlign.center,
                        style: AppFonts.subtitle,
                      ),
                      Gap(AppConstants.gap24Px.h),
                      CustomField(
                        controller: _nameController,
                        hintText: ViewConstants.petNameHint,
                        theme: theme,
                        focusNode: _focusNode,
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                left: AppConstants.gap16Px.w,
                right: AppConstants.gap16Px.w,
                top: AppConstants.gap16Px.h,
                bottom: AppConstants.gap16Px.h +
                    keyboardHeight +
                    (_focusNode.hasFocus ? barSize : 0),
              ),
              child: CustomButton(
                text: ViewConstants.next,
                onPressed: _nameController.text.trim().isEmpty
                    ? null
                    : () {
                        context
                            .read<CreatePetProfileViewModel>()
                            .setName(_nameController.text);
                        AppRouter.push(
                            context, const CreatePetProfileSpecies());
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
