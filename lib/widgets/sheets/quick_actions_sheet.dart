import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/router/app_router.dart';
import '../../config/router/app_routes.dart';
import '../../config/theme/fonts.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../translated_text.dart';
import '../../core/extensions/int.dart';
import '../../core/extensions/double.dart';

class QuickActionsSheet extends StatefulWidget {
  const QuickActionsSheet({super.key});

  @override
  State<QuickActionsSheet> createState() => _QuickActionsSheetState();
}

class _QuickActionsSheetState extends State<QuickActionsSheet> {
  late final theme = context.read<ThemeProvider>().baseTheme;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppConstants.radius24Px.w),
          topRight: Radius.circular(AppConstants.radius24Px.w),
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.gap16Px.w,
        vertical: AppConstants.gap16Px.h,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40.w,
                  height: 6.h,
                  decoration: BoxDecoration(
                    color: theme.subText.withAlpha(77),
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              ],
            ),
            SizedBox(height: AppConstants.gap24Px.h),
            TranslatedText(
              ViewConstants.quickActions,
              style: AppFonts.headerTitle(theme),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppConstants.gap24Px.h),
            SizedBox(
              width: double.infinity,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(
                    child: _QuickActionItem(
                      icon: Icons.add_circle_outline,
                      label: ViewConstants.createMemory,
                      theme: theme,
                      onTap: () {
                        AppRouter.pop(context);
                      },
                    ),
                  ),
                  Expanded(
                    child: _QuickActionItem(
                      icon: Icons.monitor_weight_outlined,
                      label: ViewConstants.logWeight,
                      theme: theme,
                      onTap: () {
                        AppRouter.pop(context);
                        AppRouter.pushNamed(
                            context, AppRoutes.logPetWeight.path);
                      },
                    ),
                  ),
                  Expanded(
                    child: _QuickActionItem(
                      icon: Icons.notification_add_outlined,
                      label: ViewConstants.addTask,
                      theme: theme,
                      onTap: () {
                        AppRouter.pop(context);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final dynamic theme;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.translucent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56.d,
            height: 56.d,
            decoration: BoxDecoration(
              color: theme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: theme.primary,
              size: 30.d,
            ),
          ),
          SizedBox(height: AppConstants.gap8Px.h),
          TranslatedText(
            label,
            style: AppFonts.labelSmall(theme).copyWith(
              color: theme.primaryText,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
