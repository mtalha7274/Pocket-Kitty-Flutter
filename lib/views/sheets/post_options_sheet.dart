import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/widgets/custom_drag_handle.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/translated_text.dart';

class PostOptionsAction {
  final String title;
  final IconData icon;
  final Color? foregroundColor;
  final Color? iconBackgroundColor;
  final VoidCallback onTap;

  const PostOptionsAction({
    required this.title,
    required this.icon,
    required this.onTap,
    this.foregroundColor,
    this.iconBackgroundColor,
  });
}

class PostOptionsSheet extends StatelessWidget {
  final List<PostOptionsAction> actions;

  const PostOptionsSheet({
    super.key,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppConstants.radius24Px),
          topRight: Radius.circular(AppConstants.radius24Px),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomDragHandle(),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppConstants.gap8Px.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var index = 0; index < actions.length; index++) ...[
                    _buildAction(context, actions[index]),
                    if (index < actions.length - 1) Gap(AppConstants.gap4Px.h),
                  ],
                ],
              ),
            ),
            Gap(AppConstants.gap8Px.h),
          ],
        ),
      ),
    );
  }

  Widget _buildAction(BuildContext context, PostOptionsAction action) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final foregroundColor = action.foregroundColor ?? theme.primaryText;
    final iconBackgroundColor =
        action.iconBackgroundColor ?? theme.dividerColor.withAlpha(120);

    return InkWell(
      onTap: () {
        Navigator.pop(context);
        action.onTap();
      },
      borderRadius: BorderRadius.circular(AppConstants.radius16Px),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap16Px.w,
          vertical: AppConstants.gap16Px.h,
        ),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.h,
              decoration: BoxDecoration(
                color: iconBackgroundColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                action.icon,
                color: foregroundColor,
                size: 20.d,
              ),
            ),
            Gap(AppConstants.gap16Px.w),
            Expanded(
              child: TranslatedText(
                action.title,
                style: TextStyle(
                  fontSize: AppConstants.font14Px.f,
                  fontWeight: FontWeight.w600,
                  color: foregroundColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
