import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/models/pet_health_models.dart';
import 'package:pet_assistant/viewmodels/pet_health_view_model.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../../viewmodels/providers/theme_provider.dart';

class WeightProgressCard extends StatelessWidget {
  final List<PetWeightLog> logs;
  final HealthChartRange selectedRange;
  final ValueChanged<HealthChartRange> onRangeChanged;
  final String displayUnit;
  final double? changeKg;
  final VoidCallback? onHistoryTap;

  const WeightProgressCard({
    super.key,
    required this.logs,
    required this.selectedRange,
    required this.onRangeChanged,
    required this.displayUnit,
    this.changeKg,
    this.onHistoryTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final latestLog = logs.isEmpty ? null : logs.last;
    final normalizedUnit = normalizeWeightUnit(displayUnit);
    final latestWeight = latestLog?.displayWeight(normalizedUnit);
    final displayChange = changeKg == null
        ? null
        : (normalizedUnit == 'lbs' ? kgToLbs(changeKg!) : changeKg!);

    return Container(
      padding: EdgeInsets.all(AppConstants.gap16Px.w),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppConstants.radius16Px.w),
        border: Border.all(color: theme.dividerColor.withAlpha(128)),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TranslatedText(
                  ViewConstants.weightProgress,
                  style: AppFonts.sectionTitle.copyWith(height: 1.2),
                ),
              ),
              if (onHistoryTap != null)
                GestureDetector(
                  key: const Key('weight_history_chip'),
                  onTap: onHistoryTap,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppConstants.gap10Px.w,
                      vertical: AppConstants.gap8Px.h,
                    ),
                    decoration: BoxDecoration(
                      color: theme.primary.withAlpha(18),
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMax,
                      ),
                      border: Border.all(color: theme.primary.withAlpha(40)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history,
                          color: theme.primary,
                          size: 16.d,
                        ),
                        Gap(AppConstants.gap4Px.w),
                        TranslatedText(
                          ViewConstants.weightHistory,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.primary,
                            fontSize: AppConstants.font12Px.f,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          Gap(AppConstants.gap12Px.h),
          _RangeSelector(
            selectedRange: selectedRange,
            onRangeChanged: onRangeChanged,
          ),
          Gap(AppConstants.gap16Px.h),
          SizedBox(
            height: 190.h,
            child: logs.isEmpty
                ? _EmptyChartState(theme: theme)
                : SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    margin: EdgeInsets.zero,
                    primaryXAxis: DateTimeAxis(
                      majorGridLines: const MajorGridLines(width: 0),
                      axisLine:
                          AxisLine(color: theme.dividerColor.withAlpha(50)),
                      majorTickLines: const MajorTickLines(size: 0),
                      dateFormat: DateFormat.MMMd(),
                      labelStyle: TextStyle(
                        color: theme.subText,
                        fontSize: 10.f,
                        fontFamily: 'Inter',
                      ),
                    ),
                    primaryYAxis: NumericAxis(
                      majorGridLines: MajorGridLines(
                        width: 1,
                        color: theme.dividerColor,
                        dashArray: const [4, 4],
                      ),
                      axisLine: const AxisLine(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      labelFormat: '{value} $normalizedUnit',
                      labelStyle: TextStyle(
                        color: theme.subText,
                        fontSize: 10.f,
                        fontFamily: 'Inter',
                      ),
                      opposedPosition: true,
                    ),
                    tooltipBehavior: TooltipBehavior(enable: true),
                    series: <SplineSeries<PetWeightLog, DateTime>>[
                      SplineSeries<PetWeightLog, DateTime>(
                        dataSource: logs,
                        xValueMapper: (PetWeightLog log, _) => log.loggedAt,
                        yValueMapper: (PetWeightLog log, _) =>
                            log.displayWeight(normalizedUnit),
                        color: theme.primary,
                        width: 3,
                        markerSettings: MarkerSettings(
                          isVisible: true,
                          height: 8.w,
                          width: 8.w,
                          color: theme.primary,
                          borderColor: theme.surface,
                          borderWidth: 2,
                        ),
                        animationDuration: 600,
                      ),
                    ],
                  ),
          ),
          Gap(AppConstants.gap20Px.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MetricColumn(
                label: ViewConstants.currentWeight,
                value: latestWeight == null
                    ? '--'
                    : '${latestWeight.toStringAsFixed(1)} $normalizedUnit',
                alignEnd: false,
              ),
              _MetricColumn(
                label: ViewConstants.changeSinceLastLog,
                value: displayChange == null
                    ? '--'
                    : '${displayChange >= 0 ? '+' : ''}${displayChange.toStringAsFixed(1)} $normalizedUnit',
                valueColor: displayChange == null
                    ? theme.primaryText
                    : displayChange >= 0
                        ? Colors.green
                        : Colors.red,
                alignEnd: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RangeSelector extends StatelessWidget {
  final HealthChartRange selectedRange;
  final ValueChanged<HealthChartRange> onRangeChanged;

  const _RangeSelector({
    required this.selectedRange,
    required this.onRangeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final items = <HealthChartRange, String>{
      HealthChartRange.oneWeek: ViewConstants.oneWeek,
      HealthChartRange.oneMonth: ViewConstants.oneMonth,
      HealthChartRange.sixMonths: ViewConstants.sixMonths,
      HealthChartRange.all: ViewConstants.all,
    };

    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: theme.background,
        borderRadius: BorderRadius.circular(AppConstants.radiusMax),
      ),
      child: Row(
        children: items.entries.map((entry) {
          final isSelected = selectedRange == entry.key;
          return Expanded(
            child: GestureDetector(
              onTap: () => onRangeChanged(entry.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(vertical: 7.h),
                decoration: BoxDecoration(
                  color: isSelected ? theme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppConstants.radiusMax),
                ),
                child: TranslatedText(
                  entry.value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected ? theme.white : theme.subText,
                    fontSize: AppConstants.font12Px.f,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool alignEnd;

  const _MetricColumn({
    required this.label,
    required this.value,
    this.valueColor,
    required this.alignEnd,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        TranslatedText(
          label,
          style: AppFonts.subtitle.copyWith(fontSize: 13.f),
        ),
        Gap(AppConstants.gap4Px.h),
        Text(
          value,
          style: AppFonts.title.copyWith(
            color: valueColor ?? theme.primaryText,
            fontSize: AppConstants.font18Px.f,
          ),
        ),
      ],
    );
  }
}

class _EmptyChartState extends StatelessWidget {
  final dynamic theme;

  const _EmptyChartState({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.background,
        borderRadius: BorderRadius.circular(AppConstants.radius12Px.w),
      ),
      child: TranslatedText(
        ViewConstants.noWeightLogsYet,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: theme.subText,
          fontSize: AppConstants.font14Px.f,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
