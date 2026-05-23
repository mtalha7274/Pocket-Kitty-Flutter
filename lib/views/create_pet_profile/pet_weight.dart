import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'pet_health_conditions.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/create_pet_profile_widgets/progress_bar.dart';
import 'package:pet_assistant/widgets/sliding_toggle.dart';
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

class CreatePetProfileWeight extends StatefulWidget {
  const CreatePetProfileWeight({super.key});

  @override
  State<CreatePetProfileWeight> createState() => _CreatePetProfileWeightState();
}

class _CreatePetProfileWeightState extends State<CreatePetProfileWeight> {
  final TextEditingController _weightController = TextEditingController();
  final FocusNode _weightFocusNode = FocusNode();
  bool _isLbs = true;

  @override
  void initState() {
    super.initState();
    final draft = context.read<CreatePetProfileViewModel>();
    final weight = draft.weight;
    if (weight != null && weight > 0) {
      _weightController.text = weight.toStringAsFixed(1);
    }
    _isLbs = draft.weightUnit == 'lbs';
  }

  @override
  void dispose() {
    _weightController.dispose();
    _weightFocusNode.dispose();
    super.dispose();
  }

  void _onInputChanged() {
    setState(() {});
  }

  bool get _isNextEnabled => _weightController.text.isNotEmpty;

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
                config: keyboardActionbuildConfig(context, [_weightFocusNode]),
                tapOutsideBehavior: TapOutsideBehavior.translucentDismiss,
                barSize: barSize,
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppConstants.gap20Px.w,
                    vertical: AppConstants.gap16Px.h,
                  ),
                  child: Column(
                    children: [
                      CreatePetProfileProgressBar(theme: theme, currentStep: 5),
                      Gap(AppConstants.gap24Px.h),
                      SizedBox(
                        width: 320.w,
                        height: 320.h,
                        child: Image.asset(
                          AppAssets.petWeightIllustration,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Gap(AppConstants.gap24Px.h),
                      TranslatedText(
                        ViewConstants.whatsYourPetsWeight,
                        textAlign: TextAlign.center,
                        style: AppFonts.title,
                      ),
                      Gap(AppConstants.gap8Px.h),
                      TranslatedText(
                        ViewConstants.petWeightSubtitle,
                        textAlign: TextAlign.center,
                        style: AppFonts.subtitle,
                      ),
                      Gap(AppConstants.gap24Px.h),
                      Gap(AppConstants.gap24Px.h),
                      CustomField(
                        controller: _weightController,
                        hintText: ViewConstants.weightHint,
                        theme: theme,
                        focusNode: _weightFocusNode,
                        textInputType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        onChanged: (value) => _onInputChanged(),
                        suffixIcon: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(
                                  right: AppConstants.gap16Px.h),
                              child: SlidingToggle(
                                height: 38.h,
                                buttonWidth: 48.w,
                                padding: 2.w,
                                fontSize: AppConstants.font14Px.f,
                                isLeftSelected: _isLbs,
                                leftLabel: tr(ViewConstants.lbs),
                                rightLabel: tr(ViewConstants.kg),
                                onLeftTap: () => setState(() => _isLbs = true),
                                onRightTap: () =>
                                    setState(() => _isLbs = false),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Gap(AppConstants.gap24Px.h),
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
                    (_weightFocusNode.hasFocus ? barSize : 0),
              ),
              child: CustomButton(
                text: ViewConstants.next,
                onPressed: _isNextEnabled
                    ? () {
                        final weight =
                            double.tryParse(_weightController.text.trim());
                        if (weight == null || weight <= 0) return;
                        context.read<CreatePetProfileViewModel>().setWeight(
                              value: weight,
                              unit:
                                  _isLbs ? ViewConstants.lbs : ViewConstants.kg,
                            );
                        AppRouter.push(
                          context,
                          const CreatePetProfileHealthConditions(),
                        );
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
