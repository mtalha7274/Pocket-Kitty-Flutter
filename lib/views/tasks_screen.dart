import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:pet_assistant/widgets/pet_app_bar.dart';
import 'package:provider/provider.dart';

import '../core/extensions/double.dart';
import '../viewmodels/providers/theme_provider.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  late final theme = context.read<ThemeProvider>().baseTheme;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            PetAppBar(
              title: "Buddy",
              subtitle: "Golden Retriever, 2 Years",
              avatarAssetPath: AppAssets.petAvatar,
            ),
            SliverToBoxAdapter(
              child: Container(
                color: theme.background,
                child: Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
                  child: Column(
                    children: [
                      Gap(AppConstants.gap20Px.h),
                      const _HealthStatusCard(),
                      Gap(AppConstants.gap20Px.h),
                      const _TasksList(),
                      Gap(100.h),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: const _FloatingAiButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

class _HealthStatusCard extends StatelessWidget {
  const _HealthStatusCard();

  @override
  Widget build(BuildContext context) {
    late final theme = context.read<ThemeProvider>().baseTheme;
    return Container(
      padding: EdgeInsets.all(AppConstants.gap20Px.w),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppConstants.radius16Px.w),
        border: Border.all(color: theme.dividerColor.withAlpha(128)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        ViewConstants.healthStatus.tr().toUpperCase(),
                        style: AppFonts.labelSmall(theme),
                      ),
                      Gap(8.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: theme.purpleDark.withAlpha(25),
                          borderRadius: BorderRadius.circular(999.w),
                          border: Border.all(
                            color: theme.purpleDark.withAlpha(51),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.auto_awesome,
                              size: 12.f,
                              color: theme.purpleDark,
                            ),
                            Gap(4.w),
                            TranslatedText(
                              ViewConstants.aiCalculated,
                              style: AppFonts.badgeSmall(theme),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Gap(AppConstants.gap4Px.h),
                  TranslatedText(
                    ViewConstants.excellent,
                    style: AppFonts.statusLarge(theme),
                  ),
                ],
              ),
              Container(
                width: 48.w,
                height: 48.w,
                decoration: BoxDecoration(
                  color: theme.healthCardBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.monitor_heart,
                  color: theme.ratingRed,
                  size: 24.f,
                ),
              ),
            ],
          ),
          Gap(AppConstants.gap16Px.h),
          Column(
            children: [
              Container(
                height: 12.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.background,
                  borderRadius: BorderRadius.circular(999.w),
                ),
                child: Stack(
                  children: [
                    FractionallySizedBox(
                      widthFactor: 0.5,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999.w),
                          gradient: LinearGradient(
                            colors: [
                              theme.ratingRed,
                              theme.ratingYellow,
                              theme.ratingGreen,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Gap(AppConstants.gap8Px.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TranslatedText(
                    ViewConstants.needsAttention,
                    style: AppFonts.ratingLabel(theme).copyWith(
                      color: theme.ratingRed,
                    ),
                  ),
                  TranslatedText(
                    ViewConstants.good,
                    style: AppFonts.ratingLabel(theme).copyWith(
                      color: theme.ratingYellow,
                    ),
                  ),
                  TranslatedText(
                    ViewConstants.excellent,
                    style: AppFonts.ratingLabel(theme).copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.ratingGreen,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Gap(AppConstants.gap24Px.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb,
                size: 24.d,
                color: const Color(0xFFfacc14),
              ),
              Gap(AppConstants.gap8Px.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TranslatedText(
                      ViewConstants.tipToMaintainHealth,
                      style: AppFonts.subtitle(theme).copyWith(
                        fontSize: AppConstants.font14Px.f,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Gap(AppConstants.gap2Px.h),
                    Text(
                      'Buddy has been very active this week! Consider adding a joint supplement to his dinner to support his recovery.',
                      style: AppFonts.subtitle(theme).copyWith(
                        fontSize: AppConstants.font14Px.f,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TasksList extends StatelessWidget {
  const _TasksList();

  @override
  Widget build(BuildContext context) {
    late final theme = context.read<ThemeProvider>().baseTheme;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TranslatedText(
              ViewConstants.todaysTasks,
              style: AppFonts.sectionTitle(theme),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: theme.primary.withAlpha(25),
                borderRadius: BorderRadius.circular(999.w),
                border: Border.all(
                  color: theme.primary.withAlpha(51),
                ),
              ),
              child: Text(
                "1/3 ${ViewConstants.completed.tr()}",
                style: TextStyle(
                  fontSize: AppConstants.font12Px.f,
                  fontWeight: FontWeight.w500,
                  color: theme.primary,
                ),
              ),
            ),
          ],
        ),
        Gap(AppConstants.gap16Px.h),
        Container(
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(AppConstants.radius16Px.w),
            border: Border.all(color: theme.dividerColor.withAlpha(128)),
          ),
          child: Column(
            children: [
              _TaskItem(
                titleKey: ViewConstants.morningFeeding,
                time: "7:00 AM",
                icon: Icons.rice_bowl,
                iconColor: theme.taskIconOrange,
                iconBg: theme.taskIconOrangeBg,
                isChecked: true,
              ),
              Divider(height: 1, color: theme.dividerColor.withAlpha(100)),
              _TaskItem(
                titleKey: ViewConstants.eveningWalk,
                time: "6:00 PM",
                icon: Icons.directions_walk,
                iconColor: theme.taskIconBlue,
                iconBg: theme.taskIconBlueBg,
                isChecked: false,
              ),
              Divider(height: 1, color: theme.dividerColor.withAlpha(100)),
              _TaskItem(
                titleKey: ViewConstants.fleaMedication,
                time: "9:00 AM",
                icon: Icons.medication,
                iconColor: theme.taskIconRed,
                iconBg: theme.taskIconRedBg,
                isChecked: false,
              ),
              const _AddReminderButton(),
            ],
          ),
        ),
      ],
    );
  }
}

class _TaskItem extends StatelessWidget {
  final String titleKey;
  final String time;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final bool isChecked;

  const _TaskItem({
    required this.titleKey,
    required this.time,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.isChecked,
  });

  @override
  Widget build(BuildContext context) {
    late final theme = context.read<ThemeProvider>().baseTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {},
        child: Padding(
          padding: EdgeInsets.symmetric(
              horizontal: AppConstants.gap16Px.w,
              vertical: AppConstants.gap12Px.h),
          child: Row(
            children: [
              Container(
                width: 24.w,
                height: 24.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isChecked ? theme.primary : Colors.transparent,
                  border: Border.all(
                    color: isChecked ? theme.primary : theme.dividerColor,
                    width: 2,
                  ),
                ),
                child: isChecked
                    ? Icon(Icons.check,
                        size: AppConstants.font16Px.f, color: theme.white)
                    : null,
              ),
              Gap(16.w),
              Expanded(
                child: Row(
                  children: [
                    TranslatedText(
                      titleKey,
                      style: AppFonts.taskItem(theme).copyWith(
                        color: isChecked ? theme.subText : theme.primaryText,
                        decoration: isChecked
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    Gap(AppConstants.gap4Px.w),
                    Text(
                      "- $time",
                      style: AppFonts.timeText(theme),
                    ),
                  ],
                ),
              ),
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20.f),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddReminderButton extends StatelessWidget {
  const _AddReminderButton();

  @override
  Widget build(BuildContext context) {
    late final theme = context.read<ThemeProvider>().baseTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {},
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Row(
            children: [
              Container(
                width: 24.w,
                height: 24.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.primary.withAlpha(102),
                    style: BorderStyle.solid,
                    width: 2,
                  ),
                ),
                child: Icon(Icons.add,
                    size: AppConstants.font16Px.f, color: theme.primary),
              ),
              Gap(12.w),
              TranslatedText(
                ViewConstants.addReminder,
                style: TextStyle(
                  fontSize: AppConstants.font14Px.f,
                  fontWeight: FontWeight.w500,
                  color: theme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FloatingAiButton extends StatelessWidget {
  const _FloatingAiButton();

  @override
  Widget build(BuildContext context) {
    late final theme = context.read<ThemeProvider>().baseTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {},
        borderRadius: BorderRadius.circular(999.w),
        child: Container(
          width: 64.h,
          height: 64.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.dailyTipGradientStart,
                theme.dailyTipGradientEnd,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: theme.dailyTipGradientEnd.withAlpha(102),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            Icons.smart_toy,
            color: theme.white,
            size: AppConstants.font32Px.f,
          ),
        ),
      ),
    );
  }
}
