import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/config/router/app_routes.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/create_pet_profile_widgets/header.dart';
import 'package:pet_assistant/widgets/create_pet_profile_widgets/progress_bar.dart';
import 'package:provider/provider.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/view_constants.dart';
import '../../core/utils/helpers.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_field.dart';
import '../../widgets/translated_text.dart';

class CreatePetProfileSpecies extends StatefulWidget {
  const CreatePetProfileSpecies({super.key});

  @override
  State<CreatePetProfileSpecies> createState() =>
      _CreatePetProfileSpeciesState();
}

class _CreatePetProfileSpeciesState extends State<CreatePetProfileSpecies> {
  String? _selectedSpecies;
  final TextEditingController _otherSpeciesController = TextEditingController();
  final FocusNode _otherSpeciesFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _otherSpeciesController.dispose();
    _otherSpeciesFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _selectSpecies(String species) {
    setState(() {
      _selectedSpecies = species;
      if (species != 'others') {
        _otherSpeciesController.clear();
      }
    });

    if (species == 'others') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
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
            CreatePetProfileHeader(theme: theme),
            Divider(height: 1.h, color: theme.dividerColor),
            Expanded(
              child: KeyboardActions(
                config: keyboardActionbuildConfig(
                    context, [_otherSpeciesFocusNode]),
                tapOutsideBehavior: TapOutsideBehavior.translucentDismiss,
                barSize: barSize,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: EdgeInsets.symmetric(
                    horizontal: AppConstants.gap20Px.w,
                    vertical: AppConstants.gap16Px.h,
                  ),
                  child: Column(
                    children: [
                      CreatePetProfileProgressBar(theme: theme, currentStep: 2),
                      Gap(AppConstants.gap24Px.h),
                      SizedBox(
                        width: 320.w,
                        height: 320.h,
                        child: Image.asset(
                          AppAssets.petSpeciesIllustration,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Gap(AppConstants.gap24Px.h),
                      TranslatedText(
                        ViewConstants.whatsYourPetsSpecies,
                        textAlign: TextAlign.center,
                        style: AppFonts.title(theme),
                      ),
                      Gap(AppConstants.gap8Px.h),
                      TranslatedText(
                        ViewConstants.petSpeciesSubtitle,
                        textAlign: TextAlign.center,
                        style: AppFonts.subtitle(theme),
                      ),
                      Gap(AppConstants.gap24Px.h),
                      Column(
                        children: [
                          _buildSpeciesButton(
                              theme, 'dogs', ViewConstants.dogs),
                          Gap(AppConstants.gap12Px.h),
                          _buildSpeciesButton(
                              theme, 'cats', ViewConstants.cats),
                          Gap(AppConstants.gap12Px.h),
                          _buildSpeciesButton(
                              theme, 'birds', ViewConstants.birds),
                          Gap(AppConstants.gap12Px.h),
                          _buildSpeciesButton(
                              theme, 'others', ViewConstants.others),
                        ],
                      ),
                      if (_selectedSpecies == 'others') ...[
                        Gap(AppConstants.gap12Px.h),
                        CustomField(
                          controller: _otherSpeciesController,
                          hintText: ViewConstants.otherSpeciesHint,
                          theme: theme,
                          focusNode: _otherSpeciesFocusNode,
                        ),
                      ],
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
                    (_otherSpeciesFocusNode.hasFocus ? barSize : 0),
              ),
              child: CustomButton(
                text: ViewConstants.next,
                onPressed: _selectedSpecies != null
                    ? () => AppRouter.pushNamed(
                        context, AppRoutes.createPetProfileStep3.path)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeciesButton(dynamic theme, String value, String textConstant) {
    final isSelected = _selectedSpecies == value;
    return GestureDetector(
      onTap: () => _selectSpecies(value),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          vertical: AppConstants.gap16Px.h,
          horizontal: AppConstants.gap24Px.w,
        ),
        decoration: BoxDecoration(
          color: isSelected ? theme.primary.withOpacity(0.1) : theme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? theme.primary : theme.inputBorder,
            width: isSelected ? 2.w : 1.w,
          ),
          boxShadow: [
            if (!isSelected)
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
          ],
        ),
        child: Center(
          child: TranslatedText(
            textConstant,
            style: TextStyle(
              fontSize: AppConstants.font16Px.f,
              fontWeight: FontWeight.bold,
              color: isSelected ? theme.primary : theme.primaryText,
            ),
          ),
        ),
      ),
    );
  }
}
