import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_ruler_slider/flutter_ruler_slider.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/resources/data_state.dart';
import 'package:pet_assistant/core/utils/ui_utils.dart';
import 'package:pet_assistant/models/pet_health_models.dart';
import 'package:pet_assistant/viewmodels/pet_health_view_model.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/sliding_toggle.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';

import '../viewmodels/providers/theme_provider.dart';

class LogPetWeightScreen extends StatefulWidget {
  const LogPetWeightScreen({super.key});

  @override
  State<LogPetWeightScreen> createState() => _LogPetWeightScreenState();
}

class _LogPetWeightScreenState extends State<LogPetWeightScreen> {
  bool _isKg = true;
  double _currentWeight = 15.0;

  @override
  void initState() {
    super.initState();
    final viewModel = context.read<PetHealthViewModel>();
    final selectedPet = viewModel.selectedPet;
    _isKg = selectedPet?.preferredWeightUnit != 'lbs';
    final latestLog = viewModel.latestWeightLog;
    if (latestLog != null) {
      _currentWeight = latestLog.displayWeight(_isKg ? 'kg' : 'lbs');
    }
  }

  void _onWeightChanged(double value) {
    setState(() {
      _currentWeight = value;
    });
  }

  void _toggleUnit(bool isKg) {
    if (_isKg == isKg) return;
    setState(() {
      _isKg = isKg;
      if (_isKg) {
        _currentWeight = _currentWeight / kgToLbsFactor;
      } else {
        _currentWeight = _currentWeight * kgToLbsFactor;
      }
    });
  }

  late final theme = context.read<ThemeProvider>().baseTheme;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PetHealthViewModel>();
    if (viewModel.selectedPet == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: TranslatedText(
              ViewConstants.petNotFound,
              style: TextStyle(color: theme.subText),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildWeightDisplay(context),
                  Gap(AppConstants.gap24Px.h),
                  _buildLastWeightInfo(context),
                  Gap(AppConstants.gap32Px.h),
                  _buildUnitToggle(context),
                  Gap(AppConstants.gap32Px.h),
                  _buildRuler(context),
                ],
              ),
            ),
            _buildSaveButton(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.gap16Px.w,
        vertical: AppConstants.gap8Px.h,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(AppConstants.radius24Px),
              child: Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.onSurface.withAlpha(25),
                ),
                child: Icon(
                  Icons.arrow_back_ios_new,
                  size: 20.w,
                  color: theme.onSurface,
                ),
              ),
            ),
          ),
          TranslatedText(
            ViewConstants.logWeight,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: AppConstants.font18Px.f,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightDisplay(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap20Px.w),
      child: Column(
        children: [
          TranslatedText(
            ViewConstants.currentWeight,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: theme.subText,
                  fontWeight: FontWeight.w500,
                ),
          ),
          Gap(AppConstants.gap8Px.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _currentWeight.toStringAsFixed(1),
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: theme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: AppConstants.font72Px.f,
                    ),
              ),
              Gap(AppConstants.gap4Px.w),
              TranslatedText(
                _isKg ? ViewConstants.kg : ViewConstants.lbs,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: theme.subText,
                      fontWeight: FontWeight.w600,
                      fontSize: AppConstants.font24Px.f,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLastWeightInfo(BuildContext context) {
    final latestLog = context.watch<PetHealthViewModel>().latestWeightLog;
    if (latestLog == null) {
      return const SizedBox.shrink();
    }

    final unit = _isKg ? 'kg' : 'lbs';
    final displayWeight = latestLog.displayWeight(unit);
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap12Px.w, vertical: AppConstants.gap4Px.h),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppConstants.radius24Px),
        border: Border.all(color: theme.dividerColor.withAlpha(50)),
      ),
      child: Text(
        tr(
          ViewConstants.lastWeight,
          args: [
            displayWeight.toStringAsFixed(1),
            _isKg ? tr(ViewConstants.kg) : tr(ViewConstants.lbs),
            DateFormat.MMMd().format(latestLog.loggedAt)
          ],
        ),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: theme.subText,
              fontWeight: FontWeight.w500,
            ),
      ),
    );
  }

  Widget _buildUnitToggle(BuildContext context) {
    return SlidingToggle(
      isLeftSelected: _isKg,
      leftLabel: ViewConstants.kg,
      rightLabel: ViewConstants.lbs,
      onLeftTap: () => _toggleUnit(true),
      onRightTap: () => _toggleUnit(false),
    );
  }

  Widget _buildRuler(BuildContext context) {
    return SizedBox(
      height: 100,
      width: double.infinity,
      child: FlutterRulerSlider(
        key: ValueKey(_isKg),
        snapping: true,
        minValue: 0,
        maxValue: 800,
        initialValue: (_currentWeight * 4).round(),
        width: MediaQuery.of(context).size.width,
        tickSpacing: 12,
        labelSpacing: 8,
        showLabels: true,
        customLabels: List.generate(201, (index) => index.toString()),
        tickStyle: TicksStyle(
          majorColor: theme.subText,
          minorColor: theme.subText.withAlpha(128),
          majorHeight: 48,
          minorHeight: 20,
          majorThickness: 2,
          minorThickness: 1,
        ),
        onValueChanged: (value) {
          _onWeightChanged(value / 4.0);
        },
      ),
    );
  }

  Widget _buildSaveButton(BuildContext context) {
    final viewModel = context.watch<PetHealthViewModel>();
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap16Px.w, vertical: AppConstants.gap16Px.h),
      child: CustomButton(
        text: ViewConstants.saveWeight,
        isLoading: viewModel.isSaving,
        onPressed: () async {
          final result = await context.read<PetHealthViewModel>().logWeight(
                weight: _currentWeight,
                unit: _isKg ? 'kg' : 'lbs',
              );
          if (!context.mounted) return;
          if (result is DataSuccess) {
            AppRouter.pop(context);
          } else if (result is DataFailed) {
            showToast(result.error ?? ViewConstants.somethingWentWrong);
          }
        },
      ),
    );
  }
}
