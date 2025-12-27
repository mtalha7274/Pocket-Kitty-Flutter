import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../../viewmodels/providers/theme_provider.dart';

class WeightProgressCard extends StatefulWidget {
  const WeightProgressCard({super.key});

  @override
  State<WeightProgressCard> createState() => _WeightProgressCardState();
}

class _WeightProgressCardState extends State<WeightProgressCard> {
  int _selectedIndex = 0;

  final List<String> _periods = [
    ViewConstants.oneWeek,
    ViewConstants.oneMonth,
    ViewConstants.sixMonths,
    ViewConstants.all,
  ];

  late final theme = context.read<ThemeProvider>().baseTheme;
  @override
  Widget build(BuildContext context) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 100.w,
                child: TranslatedText(
                  ViewConstants.weightProgress,
                  style: AppFonts.sectionTitle(theme).copyWith(height: 1.2),
                ),
              ),
              Container(
                padding: EdgeInsets.all(4.w),
                decoration: BoxDecoration(
                  color: theme.background,
                  borderRadius: BorderRadius.circular(999.w),
                ),
                child: Row(
                  children: List.generate(
                    _periods.length,
                    (index) => _PeriodButton(
                      label: _periods[index],
                      isSelected: _selectedIndex == index,
                      onTap: () {
                        setState(() {
                          _selectedIndex = index;
                        });
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          Gap(AppConstants.gap16Px.h),
          SizedBox(
            height: 180.h,
            child: SfCartesianChart(
              plotAreaBorderWidth: 0,
              margin: EdgeInsets.zero,
              primaryXAxis: CategoryAxis(
                majorGridLines: const MajorGridLines(width: 0),
                axisLine: AxisLine(color: theme.dividerColor.withAlpha(50)),
                majorTickLines: const MajorTickLines(size: 0),
                labelStyle: TextStyle(
                  color: theme.subText,
                  fontSize: 10.f,
                  fontFamily: 'Inter',
                ),
                labelPlacement: LabelPlacement.betweenTicks,
              ),
              primaryYAxis: NumericAxis(
                minimum: 14.0,
                maximum: 15.5,
                interval: 0.5,
                majorGridLines: MajorGridLines(
                  width: 1,
                  color: theme.dividerColor,
                  dashArray: [4, 4],
                ),
                axisLine: const AxisLine(width: 0),
                majorTickLines: const MajorTickLines(size: 0),
                labelStyle: TextStyle(
                  color: theme.subText,
                  fontSize: 10.f,
                  fontFamily: 'Inter',
                ),
                opposedPosition: true,
              ),
              series: <SplineSeries<_ChartData, String>>[
                SplineSeries<_ChartData, String>(
                  dataSource: [
                    _ChartData('Mon', 14.3),
                    _ChartData('Tue', 14.5),
                    _ChartData('Wed', 14.7),
                    _ChartData('Thu', 14.9),
                    _ChartData('Fri', 14.7),
                    _ChartData('Sat', 14.5),
                    _ChartData('Sun', 14.4),
                  ],
                  xValueMapper: (_ChartData data, _) => data.x,
                  yValueMapper: (_ChartData data, _) => data.y,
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
                  animationDuration: 1000,
                ),
              ],
            ),
          ),
          Gap(AppConstants.gap24Px.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TranslatedText(
                    ViewConstants.currentWeight,
                    style: AppFonts.subtitle(theme).copyWith(fontSize: 14.f),
                  ),
                  Text(
                    "15.2 kg",
                    style: AppFonts.title(theme),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  TranslatedText(
                    ViewConstants.change1W,
                    style: AppFonts.subtitle(theme).copyWith(fontSize: 14.f),
                  ),
                  Row(
                    children: [
                      Icon(Icons.arrow_upward, color: Colors.green, size: 16.f),
                      Text(
                        "+0.1 kg",
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 16.f,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PeriodButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PeriodButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    late final theme = context.read<ThemeProvider>().baseTheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: isSelected ? theme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999.w),
        ),
        child: TranslatedText(
          label,
          style: TextStyle(
            color: isSelected ? theme.white : theme.subText,
            fontSize: 12.f,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ChartData {
  final String x;
  final double y;

  _ChartData(this.x, this.y);
}
