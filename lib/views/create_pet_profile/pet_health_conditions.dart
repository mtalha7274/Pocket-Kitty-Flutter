import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/create_pet_profile_widgets/progress_bar.dart';
import 'package:provider/provider.dart';
import '../../config/router/app_router.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/view_constants.dart';
import '../../core/resources/data_state.dart';
import '../../core/utils/helpers.dart';
import '../../core/utils/ui_utils.dart';
import '../../viewmodels/create_pet_profile_view_model.dart';
import '../../viewmodels/pet_health_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_field.dart';
import '../../widgets/translated_text.dart';
import 'pet_profile_created.dart';

class CreatePetProfileHealthConditions extends StatefulWidget {
  const CreatePetProfileHealthConditions({super.key});

  @override
  State<CreatePetProfileHealthConditions> createState() =>
      _CreatePetProfileHealthConditionsState();
}

class _CreatePetProfileHealthConditionsState
    extends State<CreatePetProfileHealthConditions> {
  final TextEditingController _conditionsController = TextEditingController();
  final FocusNode _conditionsFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _conditionsController.text =
        context.read<CreatePetProfileViewModel>().healthConditions;
  }

  @override
  void dispose() {
    _conditionsController.dispose();
    _conditionsFocusNode.dispose();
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
                config:
                    keyboardActionbuildConfig(context, [_conditionsFocusNode]),
                tapOutsideBehavior: TapOutsideBehavior.translucentDismiss,
                barSize: barSize,
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                      vertical: AppConstants.gap16Px.h,
                      horizontal: AppConstants.gap20Px.w),
                  child: Column(
                    children: [
                      CreatePetProfileProgressBar(theme: theme, currentStep: 6),
                      Gap(AppConstants.gap24Px.h),
                      SizedBox(
                        width: 320.w,
                        height: 320.h,
                        child: Image.asset(
                          AppAssets.catMedicalIllustration,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Gap(AppConstants.gap24Px.h),
                      TranslatedText(
                        ViewConstants.healthConditionsTitle,
                        textAlign: TextAlign.center,
                        style: AppFonts.title,
                      ),
                      Gap(AppConstants.gap8Px.h),
                      TranslatedText(
                        ViewConstants.healthConditionsSubtitle,
                        textAlign: TextAlign.center,
                        style: AppFonts.subtitle,
                      ),
                      Gap(AppConstants.gap24Px.h),
                      CustomField(
                        controller: _conditionsController,
                        hintText: ViewConstants.healthConditionsHint,
                        theme: theme,
                        maxLines: 6,
                        focusNode: _conditionsFocusNode,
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
                    (_conditionsFocusNode.hasFocus ? barSize : 0),
              ),
              child: CustomButton(
                text: ViewConstants.completeProfile,
                isLoading:
                    context.watch<CreatePetProfileViewModel>().isSubmitting,
                onPressed: () async {
                  final draft = context.read<CreatePetProfileViewModel>();
                  draft.setHealthConditions(_conditionsController.text);
                  final result =
                      await draft.submit(context.read<PetHealthViewModel>());
                  if (!context.mounted) return;
                  if (result is DataSuccess) {
                    AppRouter.push(context, const PetProfileCreated());
                  } else if (result is DataFailed) {
                    showToast(result.error ?? ViewConstants.somethingWentWrong);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
