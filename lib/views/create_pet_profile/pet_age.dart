import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'pet_weight.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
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
import '../../widgets/custom_field.dart';
import '../../widgets/translated_text.dart';

class CreatePetProfileAge extends StatefulWidget {
  const CreatePetProfileAge({super.key});

  @override
  State<CreatePetProfileAge> createState() => _CreatePetProfileAgeState();
}

class _CreatePetProfileAgeState extends State<CreatePetProfileAge> {
  final TextEditingController _yearsController = TextEditingController();
  final TextEditingController _monthsController = TextEditingController();
  final FocusNode _yearsFocusNode = FocusNode();
  final FocusNode _monthsFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    final draft = context.read<CreatePetProfileViewModel>();
    if (draft.ageYears > 0) {
      _yearsController.text = draft.ageYears.toString();
    }
    if (draft.ageMonths > 0) {
      _monthsController.text = draft.ageMonths.toString();
    }
  }

  @override
  void dispose() {
    _yearsController.dispose();
    _monthsController.dispose();
    _yearsFocusNode.dispose();
    _monthsFocusNode.dispose();
    super.dispose();
  }

  void _onInputChanged() {
    setState(() {});
  }

  bool get _isNextEnabled =>
      _yearsController.text.isNotEmpty || _monthsController.text.isNotEmpty;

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
                config: keyboardActionbuildConfig(
                    context, [_yearsFocusNode, _monthsFocusNode]),
                tapOutsideBehavior: TapOutsideBehavior.translucentDismiss,
                barSize: barSize,
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppConstants.gap20Px.w,
                    vertical: AppConstants.gap16Px.h,
                  ),
                  child: Column(
                    children: [
                      CreatePetProfileProgressBar(theme: theme, currentStep: 4),
                      Gap(AppConstants.gap24Px.h),
                      SizedBox(
                        width: 320.w,
                        height: 320.h,
                        child: Image.asset(
                          AppAssets.petAgeIllustration,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Gap(AppConstants.gap24Px.h),
                      TranslatedText(
                        ViewConstants.whatsYourPetsAge,
                        textAlign: TextAlign.center,
                        style: AppFonts.title,
                      ),
                      Gap(AppConstants.gap8Px.h),
                      TranslatedText(
                        ViewConstants.petAgeSubtitle,
                        textAlign: TextAlign.center,
                        style: AppFonts.subtitle,
                      ),
                      Gap(AppConstants.gap24Px.h),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TranslatedText(
                                  ViewConstants.years,
                                  style: TextStyle(
                                    fontSize: 14.f,
                                    fontWeight: FontWeight.w500,
                                    color: theme
                                        .themeData.textTheme.bodyMedium?.color,
                                  ),
                                ),
                                Gap(AppConstants.gap8Px.h),
                                CustomField(
                                  controller: _yearsController,
                                  hintText: ViewConstants.yearsHint,
                                  theme: theme,
                                  focusNode: _yearsFocusNode,
                                  textInputType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                    signed: true,
                                  ),
                                  textAlign: TextAlign.center,
                                  onChanged: (value) => _onInputChanged(),
                                ),
                              ],
                            ),
                          ),
                          Gap(AppConstants.gap16Px.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TranslatedText(
                                  ViewConstants.months,
                                  style: TextStyle(
                                    fontSize: 14.f,
                                    fontWeight: FontWeight.w500,
                                    color: theme
                                        .themeData.textTheme.bodyMedium?.color,
                                  ),
                                ),
                                Gap(AppConstants.gap8Px.h),
                                CustomField(
                                  controller: _monthsController,
                                  hintText: ViewConstants.monthsHint,
                                  theme: theme,
                                  focusNode: _monthsFocusNode,
                                  textInputType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                    signed: true,
                                  ),
                                  textAlign: TextAlign.center,
                                  onChanged: (value) => _onInputChanged(),
                                ),
                              ],
                            ),
                          ),
                        ],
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
                    ((_yearsFocusNode.hasFocus || _monthsFocusNode.hasFocus)
                        ? barSize
                        : 0),
              ),
              child: CustomButton(
                text: ViewConstants.next,
                onPressed: _isNextEnabled
                    ? () {
                        context.read<CreatePetProfileViewModel>().setAge(
                              years: int.tryParse(_yearsController.text) ?? 0,
                              months: int.tryParse(_monthsController.text) ?? 0,
                            );
                        AppRouter.push(context, const CreatePetProfileWeight());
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
