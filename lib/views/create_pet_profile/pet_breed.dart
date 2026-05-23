import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'pet_age.dart';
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

class CreatePetProfileBreed extends StatefulWidget {
  const CreatePetProfileBreed({super.key});

  @override
  State<CreatePetProfileBreed> createState() => _CreatePetProfileBreedState();
}

class _CreatePetProfileBreedState extends State<CreatePetProfileBreed> {
  final TextEditingController _breedController = TextEditingController();
  final FocusNode _breedFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _breedController.text = context.read<CreatePetProfileViewModel>().breed;
  }

  @override
  void dispose() {
    _breedController.dispose();
    _breedFocusNode.dispose();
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
                config: keyboardActionbuildConfig(context, [_breedFocusNode]),
                tapOutsideBehavior: TapOutsideBehavior.translucentDismiss,
                barSize: barSize,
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
                        style: AppFonts.title,
                      ),
                      Gap(AppConstants.gap8Px.h),
                      TranslatedText(
                        ViewConstants.petBreedSubtitle,
                        textAlign: TextAlign.center,
                        style: AppFonts.subtitle,
                      ),
                      Gap(AppConstants.gap24Px.h),
                      CustomField(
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
            ),
            Padding(
              padding: EdgeInsets.only(
                left: AppConstants.gap16Px.w,
                right: AppConstants.gap16Px.w,
                top: AppConstants.gap16Px.h,
                bottom: AppConstants.gap16Px.h +
                    keyboardHeight +
                    (_breedFocusNode.hasFocus ? barSize : 0),
              ),
              child: CustomButton(
                text: ViewConstants.next,
                onPressed: _breedController.text.isNotEmpty
                    ? () {
                        context
                            .read<CreatePetProfileViewModel>()
                            .setBreed(_breedController.text);
                        AppRouter.push(context, const CreatePetProfileAge());
                      }
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
