import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/models/pet_health_models.dart';
import 'package:pet_assistant/viewmodels/pet_health_view_model.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/health/weight_progress_card.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';

import 'log_pet_weight_screen.dart';

class WeightHistoryScreen extends StatelessWidget {
  const WeightHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final viewModel = context.watch<PetHealthViewModel>();
    final logs = viewModel.weightLogs;
    final unit = viewModel.selectedPet?.preferredWeightUnit ?? 'kg';

    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Column(
          children: [
            const CustomAppBar(title: ViewConstants.weightHistory),
            Expanded(
              child: ListView(
                padding: EdgeInsets.all(AppConstants.gap16Px.w),
                children: [
                  WeightProgressCard(
                    logs: viewModel.chartWeightLogs,
                    selectedRange: viewModel.chartRange,
                    onRangeChanged: viewModel.setChartRange,
                    displayUnit: unit,
                    changeKg: viewModel.latestWeightChangeKg,
                  ),
                  Gap(AppConstants.gap16Px.h),
                  CustomButton(
                    text: ViewConstants.logWeight,
                    onPressed: () => AppRouter.push(
                      context,
                      const LogPetWeightScreen(),
                    ),
                  ),
                  Gap(AppConstants.gap16Px.h),
                  if (logs.isEmpty)
                    _EmptyHistoryState(theme: theme)
                  else
                    ...List.generate(logs.length, (index) {
                      final previous =
                          index + 1 < logs.length ? logs[index + 1] : null;
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == logs.length - 1
                              ? 0
                              : AppConstants.gap10Px.h,
                        ),
                        child: _WeightHistoryItem(
                          theme: theme,
                          log: logs[index],
                          previous: previous,
                          unit: unit,
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyHistoryState extends StatelessWidget {
  final BaseTheme theme;

  const _EmptyHistoryState({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppConstants.gap20Px.w),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppConstants.radius12Px.w),
        border: Border.all(color: theme.dividerColor.withAlpha(128)),
      ),
      child: Center(
        child: TranslatedText(
          ViewConstants.noWeightLogsYet,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: theme.subText,
            fontSize: AppConstants.font14Px.f,
          ),
        ),
      ),
    );
  }
}

class _WeightHistoryItem extends StatelessWidget {
  final BaseTheme theme;
  final PetWeightLog log;
  final PetWeightLog? previous;
  final String unit;

  const _WeightHistoryItem({
    required this.theme,
    required this.log,
    required this.previous,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final normalizedUnit = normalizeWeightUnit(unit);
    final weight = log.displayWeight(normalizedUnit);
    final change = previous == null
        ? null
        : log.displayWeight(normalizedUnit) -
            previous!.displayWeight(normalizedUnit);

    return Container(
      padding: EdgeInsets.all(AppConstants.gap14Px.w),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppConstants.radius12Px.w),
        border: Border.all(color: theme.dividerColor.withAlpha(128)),
      ),
      child: Row(
        children: [
          Container(
            width: 42.d,
            height: 42.d,
            decoration: BoxDecoration(
              color: theme.primary.withAlpha(24),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.monitor_weight_outlined,
              color: theme.primary,
              size: 22.d,
            ),
          ),
          Gap(AppConstants.gap12Px.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat.yMMMd().format(log.loggedAt),
                  style: TextStyle(
                    color: theme.primaryText,
                    fontSize: AppConstants.font15Px.f,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  DateFormat.jm().format(log.loggedAt),
                  style: TextStyle(
                    color: theme.subText,
                    fontSize: AppConstants.font12Px.f,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${weight.toStringAsFixed(1)} $normalizedUnit',
                style: TextStyle(
                  color: theme.primaryText,
                  fontSize: AppConstants.font16Px.f,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (change != null)
                Text(
                  '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)} $normalizedUnit',
                  style: TextStyle(
                    color: change >= 0 ? Colors.green : Colors.red,
                    fontSize: AppConstants.font12Px.f,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
