import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/core/extensions/context.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:pet_assistant/widgets/pet_app_bar.dart';
import 'package:pet_assistant/widgets/health/weight_progress_card.dart';

class HealthScreen extends StatelessWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Scaffold(
      backgroundColor: theme.background,
      body: CustomScrollView(
        slivers: [
          PetAppBar(
            title: "Buddy",
            subtitle: "Golden Retriever, 2 Years",
            avatarAssetPath: AppAssets.petAvatar,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(
                left: AppConstants.gap16Px.w,
                right: AppConstants.gap16Px.w,
                bottom: 100.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Gap(AppConstants.gap16Px.h),
                  const WeightProgressCard(),
                  Gap(AppConstants.gap24Px.h),
                  TranslatedText(
                    ViewConstants.weightHistory,
                    style: AppFonts.sectionTitle(theme),
                  ),
                  Gap(AppConstants.gap16Px.h),
                  const _WeightHistoryList(),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: theme.primary,
        child: Icon(Icons.add, color: theme.white, size: 32.f),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

class _WeightHistoryList extends StatelessWidget {
  const _WeightHistoryList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _HistoryItem(
          date: ViewConstants.today.tr(),
          weight: "15.2 kg",
          change: "+0.1 kg",
          isPos: true,
        ),
        Gap(AppConstants.gap12Px.h),
        _HistoryItem(
          date: ViewConstants.yesterday.tr(),
          weight: "15.1 kg",
          change: "+0.1 kg",
          isPos: true,
        ),
        Gap(AppConstants.gap12Px.h),
        _HistoryItem(
          date: "October 24, 2023",
          weight: "15.0 kg",
          change: "-0.1 kg",
          isPos: false,
        ),
        Gap(AppConstants.gap12Px.h),
        _HistoryItem(
          date: "October 23, 2023",
          weight: "15.1 kg",
          change: "-0.2 kg",
          isPos: false,
        ),
      ],
    );
  }
}

class _HistoryItem extends StatelessWidget {
  final String date;
  final String weight;
  final String change;
  final bool isPos;

  const _HistoryItem({
    required this.date,
    required this.weight,
    required this.change,
    required this.isPos,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Container(
      padding: EdgeInsets.all(AppConstants.gap12Px.w),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppConstants.radius12Px.w),
        border: Border.all(color: theme.dividerColor.withAlpha(128)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                date,
                style: TextStyle(
                  color: theme.primaryText,
                  fontWeight: FontWeight.w600,
                  fontSize: 16.f,
                ),
              ),
              Text(
                weight,
                style: TextStyle(
                  color: theme.subText,
                  fontSize: 14.f,
                ),
              ),
            ],
          ),
          Text(
            change,
            style: TextStyle(
              color: isPos ? Colors.green : Colors.red,
              fontWeight: FontWeight.w600,
              fontSize: 14.f,
            ),
          ),
        ],
      ),
    );
  }
}
