import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/resources/data_state.dart';
import 'package:pet_assistant/core/utils/ui_utils.dart';
import 'package:pet_assistant/models/pet_health_models.dart';
import 'package:pet_assistant/viewmodels/pet_health_view_model.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/views/create_pet_profile/pet_name.dart';
import 'package:pet_assistant/views/log_pet_weight_screen.dart';
import 'package:pet_assistant/views/weight_history_screen.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/custom_field.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PetHealthViewModel>().ensureLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Consumer<PetHealthViewModel>(
          builder: (context, viewModel, child) {
            if (!viewModel.hasLoaded && viewModel.pets.isEmpty) {
              if (viewModel.errorMessage != null) {
                return _HealthLoadErrorState(
                  theme: theme,
                  message: viewModel.errorMessage!,
                  onRetry: () => viewModel.loadPets(refresh: true),
                );
              }
              return Center(
                child: CircularProgressIndicator(color: theme.primary),
              );
            }

            if (viewModel.pets.isEmpty) {
              return _EmptyPetsState(theme: theme);
            }

            return RefreshIndicator(
              onRefresh: () => viewModel.loadPets(refresh: true),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppConstants.gap20Px.w,
                  AppConstants.gap18Px.h,
                  AppConstants.gap20Px.w,
                  AppConstants.gap24Px.h,
                ),
                children: [
                  _PetHeroCard(theme: theme, viewModel: viewModel),
                  Gap(AppConstants.gap18Px.h),
                  _LatestWeightCard(
                    theme: theme,
                    viewModel: viewModel,
                    onOpenHistory: _openWeightHistory,
                  ),
                  Gap(AppConstants.gap12Px.h),
                  _AddUpdateButton(
                    theme: theme,
                    onTap: () => _showActionSheet(context),
                  ),
                  Gap(AppConstants.gap18Px.h),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _TodayRemindersCard(
                            theme: theme,
                            viewModel: viewModel,
                            onOpen: _openCareReminders,
                          ),
                        ),
                        Gap(AppConstants.gap12Px.w),
                        Expanded(
                          child: _HealthHighlightsCard(
                            theme: theme,
                            viewModel: viewModel,
                            onOpen: _openHealthRecords,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _openCreatePetFlow() {
    AppRouter.push(context, const CreatePetProfile());
  }

  void _openLogWeight() {
    AppRouter.push(context, const LogPetWeightScreen());
  }

  void _openWeightHistory() {
    AppRouter.push(context, const WeightHistoryScreen());
  }

  void _openCareReminders() {
    AppRouter.push(context, const CareRemindersScreen());
  }

  void _openHealthRecords() {
    AppRouter.push(context, const HealthRecordsScreen());
  }

  Future<void> _showActionSheet(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _HealthActionsSheet(
        onLogWeight: () {
          AppRouter.pop(sheetContext);
          _openLogWeight();
        },
        onAddReminder: () {
          AppRouter.pop(sheetContext);
          showHealthReminderSheet(context);
        },
        onAddRecord: () {
          AppRouter.pop(sheetContext);
          showHealthRecordSheet(context);
        },
        onAddPet: () {
          AppRouter.pop(sheetContext);
          _openCreatePetFlow();
        },
      ),
    );
  }
}

Future<void> showHealthReminderSheet(BuildContext context) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _ReminderSheet(),
  );
}

Future<void> showHealthRecordSheet(BuildContext context) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _HealthRecordSheet(),
  );
}

class CareRemindersScreen extends StatelessWidget {
  const CareRemindersScreen({super.key});

  Future<void> _completeReminder(
    PetHealthViewModel viewModel,
    PetCareReminder reminder,
  ) async {
    final result = await viewModel.completeReminder(reminder);
    if (result is DataFailed) {
      showToast(result.error ?? ViewConstants.somethingWentWrong);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Column(
          children: [
            const CustomAppBar(title: ViewConstants.careReminders),
            Expanded(
              child: Consumer<PetHealthViewModel>(
                builder: (context, viewModel, child) {
                  final todayReminders = viewModel.todayReminders;
                  final upcomingReminders = viewModel.careReminders
                      .where(
                        (reminder) =>
                            !PetHealthViewModel.isReminderDueToday(reminder),
                      )
                      .toList()
                    ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
                  final hasReminders =
                      todayReminders.isNotEmpty || upcomingReminders.isNotEmpty;

                  return RefreshIndicator(
                    onRefresh: viewModel.refreshSelectedPet,
                    child: ListView(
                      padding: EdgeInsets.all(AppConstants.gap20Px.w),
                      children: [
                        CustomButton(
                          text: ViewConstants.addReminder,
                          onPressed: () => showHealthReminderSheet(context),
                        ),
                        Gap(AppConstants.gap16Px.h),
                        if (!hasReminders)
                          _DetailEmptyState(
                            theme: theme,
                            icon: Icons.event_available_outlined,
                            text: ViewConstants.noRemindersToday,
                          )
                        else ...[
                          if (todayReminders.isNotEmpty)
                            _DetailSection(
                              theme: theme,
                              title: ViewConstants.todaysTasks,
                              children: todayReminders.map((reminder) {
                                final completed = viewModel
                                    .isReminderCompletedToday(reminder);
                                return _ReminderRow(
                                  theme: theme,
                                  reminder: reminder,
                                  completed: completed,
                                  onTap: completed
                                      ? null
                                      : () => _completeReminder(
                                            viewModel,
                                            reminder,
                                          ),
                                );
                              }).toList(),
                            ),
                          if (todayReminders.isNotEmpty &&
                              upcomingReminders.isNotEmpty)
                            Gap(AppConstants.gap12Px.h),
                          if (upcomingReminders.isNotEmpty)
                            _DetailSection(
                              theme: theme,
                              title: ViewConstants.upcoming,
                              children: upcomingReminders.map((reminder) {
                                final completed = viewModel
                                    .isReminderCompletedToday(reminder);
                                return _ReminderRow(
                                  theme: theme,
                                  reminder: reminder,
                                  completed: completed,
                                  subtitle: DateFormat.MMMd()
                                      .add_jm()
                                      .format(reminder.dueAt),
                                  onTap: completed
                                      ? null
                                      : () => _completeReminder(
                                            viewModel,
                                            reminder,
                                          ),
                                );
                              }).toList(),
                            ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HealthRecordsScreen extends StatelessWidget {
  const HealthRecordsScreen({super.key});

  Future<void> _resolveRecord(
    PetHealthViewModel viewModel,
    PetHealthRecord record,
  ) async {
    final result = await viewModel.resolveHealthRecord(record);
    if (result is DataFailed) {
      showToast(result.error ?? ViewConstants.somethingWentWrong);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Column(
          children: [
            const CustomAppBar(title: ViewConstants.healthRecords),
            Expanded(
              child: Consumer<PetHealthViewModel>(
                builder: (context, viewModel, child) {
                  final records = viewModel.activeHealthRecords;

                  return RefreshIndicator(
                    onRefresh: viewModel.refreshSelectedPet,
                    child: ListView(
                      padding: EdgeInsets.all(AppConstants.gap20Px.w),
                      children: [
                        CustomButton(
                          text: ViewConstants.addHealthRecord,
                          onPressed: () => showHealthRecordSheet(context),
                        ),
                        Gap(AppConstants.gap16Px.h),
                        if (records.isEmpty)
                          _DetailEmptyState(
                            theme: theme,
                            icon: Icons.medical_information_outlined,
                            text: ViewConstants.noHealthRecords,
                          )
                        else
                          _DetailSection(
                            theme: theme,
                            title: ViewConstants.activeHealthRecords,
                            children: records.map((record) {
                              return _HealthRecordRow(
                                theme: theme,
                                record: record,
                                onResolve: () => _resolveRecord(
                                  viewModel,
                                  record,
                                ),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PetHeroCard extends StatelessWidget {
  final BaseTheme theme;
  final PetHealthViewModel viewModel;

  const _PetHeroCard({
    required this.theme,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    final selectedPet = viewModel.selectedPet;
    final subtitle = selectedPet?.subtitle() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 56.d,
              height: 56.d,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.surface,
                border: Border.all(color: theme.dividerColor),
                image: const DecorationImage(
                  image: AssetImage(AppAssets.petAvatar),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Gap(AppConstants.gap12Px.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TranslatedText(
                    ViewConstants.healthDashboard,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.primary,
                      fontSize: AppConstants.font12Px.f,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Gap(AppConstants.gap2Px.h),
                  Text(
                    selectedPet?.displayName ?? ViewConstants.unknown.tr(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.title.copyWith(
                      color: theme.primaryText,
                      fontSize: AppConstants.font22Px.f,
                      height: 1.05,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.subText,
                        fontSize: AppConstants.font13Px.f,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            if (viewModel.pets.length > 3)
              _PetSwitchPill(theme: theme, viewModel: viewModel),
          ],
        ),
        if (viewModel.pets.length > 1) ...[
          Gap(AppConstants.gap14Px.h),
          _PetSwitcherStrip(theme: theme, viewModel: viewModel),
        ],
      ],
    );
  }
}

class _PetSwitcherStrip extends StatelessWidget {
  final BaseTheme theme;
  final PetHealthViewModel viewModel;

  const _PetSwitcherStrip({
    required this.theme,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: viewModel.pets
            .where((pet) => pet.id != null)
            .map(
              (pet) => Padding(
                padding: EdgeInsets.only(right: AppConstants.gap8Px.w),
                child: _PetSwitcherChip(
                  theme: theme,
                  pet: pet,
                  selected: pet.id == viewModel.selectedPetId,
                  onTap: () => unawaited(viewModel.selectPet(pet.id!)),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _PetSwitcherChip extends StatelessWidget {
  final BaseTheme theme;
  final PetProfile pet;
  final bool selected;
  final VoidCallback onTap;

  const _PetSwitcherChip({
    required this.theme,
    required this.pet,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: selected ? null : onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusMax),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.gap12Px.w,
            vertical: AppConstants.gap8Px.h,
          ),
          decoration: BoxDecoration(
            color: selected ? theme.primary.withAlpha(22) : theme.surface,
            borderRadius: BorderRadius.circular(AppConstants.radiusMax),
            border: Border.all(
              color:
                  selected ? theme.primary.withAlpha(120) : theme.dividerColor,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check, color: theme.primary, size: 15.d),
                Gap(AppConstants.gap6Px.w),
              ],
              Text(
                pet.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? theme.primary : theme.primaryText,
                  fontSize: AppConstants.font12Px.f,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PetSwitchPill extends StatelessWidget {
  final BaseTheme theme;
  final PetHealthViewModel viewModel;

  const _PetSwitchPill({
    required this.theme,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: ViewConstants.selectPet.tr(),
      color: theme.surface,
      onSelected: (petId) {
        unawaited(viewModel.selectPet(petId));
      },
      itemBuilder: (context) => viewModel.pets
          .where((pet) => pet.id != null)
          .map(
            (pet) => PopupMenuItem<int>(
              value: pet.id!,
              child: Row(
                children: [
                  Icon(
                    pet.id == viewModel.selectedPetId
                        ? Icons.check_circle
                        : Icons.pets_outlined,
                    color: pet.id == viewModel.selectedPetId
                        ? theme.primary
                        : theme.subText,
                    size: 20.d,
                  ),
                  Gap(AppConstants.gap8Px.w),
                  Expanded(
                    child: Text(
                      pet.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap10Px.w,
          vertical: AppConstants.gap8Px.h,
        ),
        decoration: BoxDecoration(
          color: theme.primary.withAlpha(14),
          borderRadius: BorderRadius.circular(AppConstants.radiusMax),
          border: Border.all(color: theme.primary.withAlpha(44)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swap_horiz, color: theme.primary, size: 17.d),
            Gap(AppConstants.gap4Px.w),
            Icon(Icons.keyboard_arrow_down, color: theme.primary, size: 18.d),
          ],
        ),
      ),
    );
  }
}

class _LatestWeightCard extends StatelessWidget {
  final BaseTheme theme;
  final PetHealthViewModel viewModel;
  final VoidCallback onOpenHistory;

  const _LatestWeightCard({
    required this.theme,
    required this.viewModel,
    required this.onOpenHistory,
  });

  @override
  Widget build(BuildContext context) {
    final latestLog = viewModel.latestWeightLog;
    final unit = normalizeWeightUnit(
      viewModel.selectedPet?.preferredWeightUnit ?? 'kg',
    );
    final weight = latestLog?.displayWeight(unit);
    final changeKg = viewModel.latestWeightChangeKg;
    final change = changeKg == null
        ? null
        : unit == 'lbs'
            ? kgToLbs(changeKg)
            : changeKg;

    return _SectionCard(
      key: const Key('health_current_weight_card'),
      theme: theme,
      onTap: onOpenHistory,
      interactionKey: const Key('health_weight_history_icon'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TranslatedText(
                  ViewConstants.currentWeight,
                  style: TextStyle(
                    color: theme.subText,
                    fontSize: AppConstants.font12Px.f,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Icon(
                Icons.history,
                color: theme.primary,
                size: 22.d,
              ),
            ],
          ),
          Gap(AppConstants.gap10Px.h),
          if (weight == null) ...[
            TranslatedText(
              ViewConstants.noWeightLogsYet,
              style: AppFonts.title.copyWith(
                color: theme.primaryText,
                fontSize: AppConstants.font22Px.f,
              ),
            ),
            Gap(AppConstants.gap4Px.h),
            TranslatedText(
              ViewConstants.logWeightPrompt,
              style: TextStyle(
                color: theme.subText,
                fontSize: AppConstants.font13Px.f,
              ),
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  weight.toStringAsFixed(1),
                  style: AppFonts.title.copyWith(
                    color: theme.primaryText,
                    fontSize: AppConstants.font32Px.f,
                    height: 1,
                  ),
                ),
                Gap(AppConstants.gap4Px.w),
                Padding(
                  padding: EdgeInsets.only(bottom: AppConstants.gap4Px.h),
                  child: Text(
                    unit,
                    style: TextStyle(
                      color: theme.subText,
                      fontSize: AppConstants.font14Px.f,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (change != null) ...[
                  Gap(AppConstants.gap10Px.w),
                  Padding(
                    padding: EdgeInsets.only(bottom: AppConstants.gap2Px.h),
                    child: _TinyChip(
                      theme: theme,
                      color: change >= 0 ? theme.ratingGreen : theme.ratingRed,
                      icon:
                          change >= 0 ? Icons.trending_up : Icons.trending_down,
                      label:
                          '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)} $unit',
                    ),
                  ),
                ],
              ],
            ),
            Gap(AppConstants.gap8Px.h),
            _TinyChip(
              theme: theme,
              color: theme.taskIconBlue,
              icon: Icons.schedule,
              label: DateFormat.MMMd().add_jm().format(latestLog!.loggedAt),
            ),
          ],
        ],
      ),
    );
  }
}

class _AddUpdateButton extends StatelessWidget {
  final BaseTheme theme;
  final VoidCallback onTap;

  const _AddUpdateButton({
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('health_add_update_button'),
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusMax),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.gap16Px.w,
            vertical: AppConstants.gap14Px.h,
          ),
          decoration: BoxDecoration(
            color: theme.primary,
            borderRadius: BorderRadius.circular(AppConstants.radiusMax),
          ),
          child: Row(
            children: [
              Icon(Icons.add, color: theme.white, size: 22.d),
              Gap(AppConstants.gap10Px.w),
              Expanded(
                child: TranslatedText(
                  ViewConstants.addHealthUpdate,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.white,
                    fontSize: AppConstants.font15Px.f,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                width: 28.d,
                height: 28.d,
                decoration: BoxDecoration(
                  color: theme.white.withAlpha(42),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.keyboard_arrow_up,
                  color: theme.white,
                  size: 20.d,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayRemindersCard extends StatelessWidget {
  final BaseTheme theme;
  final PetHealthViewModel viewModel;
  final VoidCallback onOpen;

  const _TodayRemindersCard({
    required this.theme,
    required this.viewModel,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final reminders = viewModel.todayReminders;
    final completed = reminders
        .where((reminder) => viewModel.isReminderCompletedToday(reminder))
        .length;

    return _SummaryTileCard(
      key: const Key('health_tasks_summary_card'),
      theme: theme,
      icon: Icons.event_note_outlined,
      color: theme.taskIconOrange,
      title: ViewConstants.todaysTasks,
      value: reminders.length.toString(),
      subtitle: reminders.isEmpty
          ? ViewConstants.noRemindersToday.tr()
          : '$completed/${reminders.length} ${ViewConstants.completed.tr()}',
      onTap: onOpen,
    );
  }
}

class _ReminderRow extends StatelessWidget {
  final BaseTheme theme;
  final PetCareReminder reminder;
  final bool completed;
  final String? subtitle;
  final VoidCallback? onTap;

  const _ReminderRow({
    required this.theme,
    required this.reminder,
    required this.completed,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = _colorForReminderType(theme, reminder.reminderType);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radius12Px.w),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: AppConstants.gap8Px.h),
          child: Row(
            children: [
              Container(
                width: 36.d,
                height: 36.d,
                decoration: BoxDecoration(
                  color: completed ? accent : accent.withAlpha(22),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  completed
                      ? Icons.check
                      : _iconForReminderType(
                          reminder.reminderType,
                        ),
                  color: completed ? theme.white : accent,
                  size: 19.d,
                ),
              ),
              Gap(AppConstants.gap12Px.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: completed ? theme.subText : theme.primaryText,
                        fontSize: AppConstants.font14Px.f,
                        fontWeight: FontWeight.w800,
                        decoration:
                            completed ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    Text(
                      subtitle ?? DateFormat.jm().format(reminder.dueAt),
                      style: TextStyle(
                        color: theme.subText,
                        fontSize: AppConstants.font12Px.f,
                      ),
                    ),
                  ],
                ),
              ),
              if (!completed)
                Icon(Icons.radio_button_unchecked, color: accent, size: 20.d),
            ],
          ),
        ),
      ),
    );
  }
}

class _HealthHighlightsCard extends StatelessWidget {
  final BaseTheme theme;
  final PetHealthViewModel viewModel;
  final VoidCallback onOpen;

  const _HealthHighlightsCard({
    required this.theme,
    required this.viewModel,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final records = viewModel.activeHealthRecords;

    return _SummaryTileCard(
      key: const Key('health_records_summary_card'),
      theme: theme,
      icon: Icons.local_hospital_outlined,
      color: theme.ratingRed,
      title: ViewConstants.activeHealthRecords,
      value: records.length.toString(),
      subtitle: records.isEmpty
          ? ViewConstants.noHealthRecords.tr()
          : ViewConstants.healthRecords.tr(),
      onTap: onOpen,
    );
  }
}

class _HealthRecordRow extends StatelessWidget {
  final BaseTheme theme;
  final PetHealthRecord record;
  final VoidCallback onResolve;

  const _HealthRecordRow({
    required this.theme,
    required this.record,
    required this.onResolve,
  });

  @override
  Widget build(BuildContext context) {
    final accent = _colorForRecordType(theme, record.recordType);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppConstants.gap8Px.h),
      child: Row(
        children: [
          _AccentIcon(
            icon: _iconForRecordType(record.recordType),
            foreground: accent,
            background: accent.withAlpha(20),
          ),
          Gap(AppConstants.gap12Px.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.primaryText,
                    fontSize: AppConstants.font14Px.f,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if ((record.description ?? '').trim().isNotEmpty)
                  Text(
                    record.description!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.subText,
                      fontSize: AppConstants.font12Px.f,
                    ),
                  ),
              ],
            ),
          ),
          TextButton(
            onPressed: onResolve,
            child: TranslatedText(
              ViewConstants.resolve,
              style: TextStyle(
                color: accent,
                fontSize: AppConstants.font12Px.f,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryTileCard extends StatelessWidget {
  final BaseTheme theme;
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String subtitle;
  final VoidCallback onTap;

  const _SummaryTileCard({
    super.key,
    required this.theme,
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radius16Px.w),
        child: Ink(
          padding: EdgeInsets.all(AppConstants.gap16Px.w),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(AppConstants.radius16Px.w),
            border: Border.all(color: theme.dividerColor),
          ),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.max,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42.d,
                      height: 42.d,
                      decoration: BoxDecoration(
                        color: color.withAlpha(22),
                        borderRadius: BorderRadius.circular(
                          AppConstants.radius12Px.w,
                        ),
                      ),
                      child: Icon(icon, color: color, size: 22.d),
                    ),
                    const Spacer(),
                    Icon(Icons.chevron_right, color: theme.subText, size: 20.d),
                  ],
                ),
                Gap(AppConstants.gap12Px.h),
                TranslatedText(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.primaryText,
                    fontSize: AppConstants.font14Px.f,
                    fontWeight: FontWeight.w900,
                    height: 1.2,
                  ),
                ),
                Gap(AppConstants.gap8Px.h),
                Text(
                  value,
                  style: TextStyle(
                    color: theme.primaryText,
                    fontSize: AppConstants.font24Px.f,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                Gap(AppConstants.gap4Px.h),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.subText,
                    fontSize: AppConstants.font10Px.f,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final BaseTheme theme;
  final String title;
  final List<Widget> children;

  const _DetailSection({
    required this.theme,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      theme: theme,
      header: _SectionHeader(
        theme: theme,
        title: title,
        icon: Icons.list_alt_outlined,
        color: theme.primary,
      ),
      child: Column(children: children),
    );
  }
}

class _DetailEmptyState extends StatelessWidget {
  final BaseTheme theme;
  final IconData icon;
  final String text;

  const _DetailEmptyState({
    required this.theme,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      theme: theme,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: AppConstants.gap20Px.h),
        child: Column(
          children: [
            Container(
              width: 52.d,
              height: 52.d,
              decoration: BoxDecoration(
                color: theme.primary.withAlpha(18),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: theme.primary, size: 26.d),
            ),
            Gap(AppConstants.gap12Px.h),
            TranslatedText(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.subText,
                fontSize: AppConstants.font14Px.f,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HealthActionsSheet extends StatelessWidget {
  final VoidCallback onLogWeight;
  final VoidCallback onAddReminder;
  final VoidCallback onAddRecord;
  final VoidCallback onAddPet;

  const _HealthActionsSheet({
    required this.onLogWeight,
    required this.onAddReminder,
    required this.onAddRecord,
    required this.onAddPet,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return _SheetScaffold(
      key: const Key('health_actions_sheet'),
      theme: theme,
      bottomInset: 0,
      title: ViewConstants.addHealthUpdate,
      child: Column(
        children: [
          _ActionSheetRow(
            theme: theme,
            icon: Icons.monitor_weight_outlined,
            color: theme.primary,
            title: ViewConstants.logWeight,
            onTap: onLogWeight,
          ),
          _ActionSheetRow(
            theme: theme,
            icon: Icons.alarm_add_outlined,
            color: theme.taskIconOrange,
            title: ViewConstants.addReminder,
            onTap: onAddReminder,
          ),
          _ActionSheetRow(
            theme: theme,
            icon: Icons.medical_information_outlined,
            color: theme.ratingRed,
            title: ViewConstants.addHealthRecord,
            onTap: onAddRecord,
          ),
          _ActionSheetRow(
            theme: theme,
            icon: Icons.pets_outlined,
            color: theme.purple600,
            title: ViewConstants.addPet,
            onTap: onAddPet,
          ),
        ],
      ),
    );
  }
}

class _ActionSheetRow extends StatelessWidget {
  final BaseTheme theme;
  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;

  const _ActionSheetRow({
    required this.theme,
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radius16Px.w),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: AppConstants.gap8Px.h),
          child: Row(
            children: [
              _AccentIcon(
                icon: icon,
                foreground: color,
                background: color.withAlpha(24),
              ),
              Gap(AppConstants.gap12Px.w),
              Expanded(
                child: TranslatedText(
                  title,
                  style: TextStyle(
                    color: theme.primaryText,
                    fontSize: AppConstants.font15Px.f,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, color: theme.subText, size: 22.d),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final BaseTheme theme;
  final Widget child;
  final Widget? header;
  final VoidCallback? onTap;
  final Key? interactionKey;

  const _SectionCard({
    super.key,
    required this.theme,
    required this.child,
    this.header,
    this.onTap,
    this.interactionKey,
  });

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: theme.surface,
      borderRadius: BorderRadius.circular(AppConstants.radius16Px.w),
      border: Border.all(color: theme.dividerColor),
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null) ...[
          header!,
          Gap(AppConstants.gap10Px.h),
        ],
        child,
      ],
    );

    if (onTap == null) {
      return Container(
        padding: EdgeInsets.all(AppConstants.gap16Px.w),
        decoration: decoration,
        child: content,
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: interactionKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radius16Px.w),
        child: Ink(
          padding: EdgeInsets.all(AppConstants.gap16Px.w),
          decoration: decoration,
          child: content,
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final BaseTheme theme;
  final String title;
  final IconData icon;
  final Color color;

  const _SectionHeader({
    required this.theme,
    required this.title,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20.d),
        Gap(AppConstants.gap8Px.w),
        Expanded(
          child: TranslatedText(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.sectionTitle.copyWith(
              color: theme.primaryText,
              fontSize: AppConstants.font16Px.f,
            ),
          ),
        ),
      ],
    );
  }
}

class _AccentIcon extends StatelessWidget {
  final IconData icon;
  final Color foreground;
  final Color background;

  const _AccentIcon({
    required this.icon,
    required this.foreground,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42.d,
      height: 42.d,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppConstants.radius12Px.w),
      ),
      child: Icon(icon, color: foreground, size: 22.d),
    );
  }
}

class _TinyChip extends StatelessWidget {
  final BaseTheme theme;
  final Color color;
  final IconData icon;
  final String label;

  const _TinyChip({
    required this.theme,
    required this.color,
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.gap8Px.w,
        vertical: AppConstants.gap4Px.h,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(18),
        borderRadius: BorderRadius.circular(AppConstants.radiusMax),
        border: Border.all(color: color.withAlpha(32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14.d),
          Gap(AppConstants.gap4Px.w),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: AppConstants.font10Px.f,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPetsState extends StatelessWidget {
  final BaseTheme theme;

  const _EmptyPetsState({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(AppConstants.gap24Px.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            AppAssets.petProfileSuccessIllustration,
            width: 220.w,
            height: 220.h,
            fit: BoxFit.contain,
          ),
          Gap(AppConstants.gap24Px.h),
          TranslatedText(
            ViewConstants.noPetsYet,
            textAlign: TextAlign.center,
            style: AppFonts.title,
          ),
          Gap(AppConstants.gap8Px.h),
          TranslatedText(
            ViewConstants.trackFirstPet,
            textAlign: TextAlign.center,
            style: AppFonts.subtitle,
          ),
          Gap(AppConstants.gap24Px.h),
          CustomButton(
            text: ViewConstants.addPet,
            onPressed: () => AppRouter.push(context, const CreatePetProfile()),
          ),
        ],
      ),
    );
  }
}

class _HealthLoadErrorState extends StatelessWidget {
  final BaseTheme theme;
  final String message;
  final VoidCallback onRetry;

  const _HealthLoadErrorState({
    required this.theme,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(AppConstants.gap24Px.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            color: theme.ratingRed,
            size: 42.d,
          ),
          Gap(AppConstants.gap16Px.h),
          TranslatedText(
            ViewConstants.somethingWentWrong,
            textAlign: TextAlign.center,
            style: AppFonts.title,
          ),
          Gap(AppConstants.gap8Px.h),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppFonts.subtitle,
          ),
          Gap(AppConstants.gap24Px.h),
          CustomButton(
            text: ViewConstants.retry,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

class _ReminderSheet extends StatefulWidget {
  const _ReminderSheet();

  @override
  State<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<_ReminderSheet> {
  final _titleController = TextEditingController();
  String _type = 'FEEDING';
  bool _daily = true;
  TimeOfDay _time = TimeOfDay.now();

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return _SheetScaffold(
      theme: theme,
      bottomInset: bottomInset,
      title: ViewConstants.addReminder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomField(
            controller: _titleController,
            hintText: ViewConstants.reminderTitleHint,
            theme: theme,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
          ),
          Gap(AppConstants.gap16Px.h),
          _ChoiceWrap(
            theme: theme,
            selectedValue: _type,
            choices: const {
              'FEEDING': ViewConstants.feeding,
              'MEDICATION': ViewConstants.medication,
              'WALK': ViewConstants.walk,
              'GROOMING': ViewConstants.grooming,
              'OTHER': ViewConstants.otherCare,
            },
            onChanged: (value) => setState(() => _type = value),
          ),
          Gap(AppConstants.gap12Px.h),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _daily,
            onChanged: (value) => setState(() => _daily = value),
            title: TranslatedText(ViewConstants.daily),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.schedule, color: theme.primary),
            title: Text(_time.format(context)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: _time,
              );
              if (picked != null) {
                setState(() => _time = picked);
              }
            },
          ),
          Gap(AppConstants.gap16Px.h),
          CustomButton(
            text: ViewConstants.saveReminder,
            onPressed: _titleController.text.trim().isEmpty
                ? null
                : () async {
                    final now = DateTime.now();
                    final dueAt = DateTime(
                      now.year,
                      now.month,
                      now.day,
                      _time.hour,
                      _time.minute,
                    );
                    final result =
                        await context.read<PetHealthViewModel>().addReminder(
                              title: _titleController.text,
                              reminderType: _type,
                              dueAt: dueAt,
                              repeatRule: _daily ? 'DAILY' : null,
                            );
                    if (!context.mounted) return;
                    if (result is DataSuccess) {
                      AppRouter.pop(context);
                    } else if (result is DataFailed) {
                      showToast(
                        result.error ?? ViewConstants.somethingWentWrong,
                      );
                    }
                  },
          ),
        ],
      ),
    );
  }
}

class _HealthRecordSheet extends StatefulWidget {
  const _HealthRecordSheet();

  @override
  State<_HealthRecordSheet> createState() => _HealthRecordSheetState();
}

class _HealthRecordSheetState extends State<_HealthRecordSheet> {
  final _titleController = TextEditingController();
  final _detailsController = TextEditingController();
  String _type = 'CONDITION';

  @override
  void dispose() {
    _titleController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return _SheetScaffold(
      theme: theme,
      bottomInset: bottomInset,
      title: ViewConstants.addHealthRecord,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChoiceWrap(
            theme: theme,
            selectedValue: _type,
            choices: const {
              'CONDITION': ViewConstants.conditions,
              'VACCINE': ViewConstants.vaccine,
              'VET_VISIT': ViewConstants.vetVisit,
              'NOTE': ViewConstants.note,
            },
            onChanged: (value) => setState(() => _type = value),
          ),
          Gap(AppConstants.gap16Px.h),
          CustomField(
            controller: _titleController,
            hintText: ViewConstants.recordTitleHint,
            theme: theme,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
          ),
          Gap(AppConstants.gap12Px.h),
          CustomField(
            controller: _detailsController,
            hintText: ViewConstants.recordDetailsHint,
            theme: theme,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
          ),
          Gap(AppConstants.gap16Px.h),
          CustomButton(
            text: ViewConstants.saveRecord,
            onPressed: _titleController.text.trim().isEmpty
                ? null
                : () async {
                    final result = await context
                        .read<PetHealthViewModel>()
                        .addHealthRecord(
                          recordType: _type,
                          title: _titleController.text,
                          description: _detailsController.text,
                        );
                    if (!context.mounted) return;
                    if (result is DataSuccess) {
                      AppRouter.pop(context);
                    } else if (result is DataFailed) {
                      showToast(
                        result.error ?? ViewConstants.somethingWentWrong,
                      );
                    }
                  },
          ),
        ],
      ),
    );
  }
}

class _SheetScaffold extends StatelessWidget {
  final BaseTheme theme;
  final double bottomInset;
  final String title;
  final Widget child;

  const _SheetScaffold({
    super.key,
    required this.theme,
    required this.bottomInset,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: theme.background,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.radius24Px.w),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppConstants.gap20Px.w,
        AppConstants.gap10Px.h,
        AppConstants.gap20Px.w,
        AppConstants.gap20Px.h + bottomInset,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 42.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: theme.dividerColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Gap(AppConstants.gap16Px.h),
              TranslatedText(title, style: AppFonts.sectionTitle),
              Gap(AppConstants.gap16Px.h),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceWrap extends StatelessWidget {
  final BaseTheme theme;
  final String selectedValue;
  final Map<String, String> choices;
  final ValueChanged<String> onChanged;

  const _ChoiceWrap({
    required this.theme,
    required this.selectedValue,
    required this.choices,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppConstants.gap8Px.w,
      runSpacing: AppConstants.gap8Px.h,
      children: choices.entries.map((entry) {
        final selected = selectedValue == entry.key;
        return ChoiceChip(
          selected: selected,
          label: TranslatedText(entry.value),
          onSelected: (_) => onChanged(entry.key),
          selectedColor: theme.primary.withAlpha(35),
          labelStyle: TextStyle(
            color: selected ? theme.primary : theme.primaryText,
            fontWeight: FontWeight.w700,
          ),
          side: BorderSide(
            color: selected ? theme.primary : theme.dividerColor,
          ),
          backgroundColor: theme.surface,
        );
      }).toList(),
    );
  }
}

IconData _iconForReminderType(String type) {
  switch (type.toUpperCase()) {
    case 'FEEDING':
      return Icons.restaurant_outlined;
    case 'MEDICATION':
      return Icons.medication_outlined;
    case 'WALK':
      return Icons.directions_walk;
    case 'GROOMING':
      return Icons.content_cut;
    default:
      return Icons.event_note_outlined;
  }
}

IconData _iconForRecordType(String type) {
  switch (type.toUpperCase()) {
    case 'VACCINE':
      return Icons.vaccines_outlined;
    case 'VET_VISIT':
      return Icons.local_hospital_outlined;
    case 'NOTE':
      return Icons.notes_outlined;
    default:
      return Icons.medical_services_outlined;
  }
}

Color _colorForReminderType(BaseTheme theme, String type) {
  switch (type.toUpperCase()) {
    case 'FEEDING':
      return theme.taskIconOrange;
    case 'MEDICATION':
      return theme.ratingRed;
    case 'WALK':
      return theme.taskIconBlue;
    case 'GROOMING':
      return theme.purple600;
    default:
      return theme.primary;
  }
}

Color _colorForRecordType(BaseTheme theme, String type) {
  switch (type.toUpperCase()) {
    case 'VACCINE':
      return theme.ratingGreen;
    case 'VET_VISIT':
      return theme.taskIconBlue;
    case 'NOTE':
      return theme.purple600;
    default:
      return theme.ratingRed;
  }
}
