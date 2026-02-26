import 'package:flutter/material.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:provider/provider.dart';

import '../viewmodels/providers/theme_provider.dart';
import 'translated_text.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? leftIcon;
  final String? title;
  final Color? titleColor;
  final Widget? rightAction;
  final VoidCallback? onLeftTap;
  final VoidCallback? onRightTap;
  final bool showBottomBorder;

  const CustomAppBar({
    super.key,
    this.leftIcon,
    this.title,
    this.titleColor,
    this.rightAction,
    this.onLeftTap,
    this.onRightTap,
    this.showBottomBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    return Container(
      height: preferredSize.height,
      decoration: BoxDecoration(
        border: showBottomBorder
            ? Border(
                bottom: BorderSide(
                  color: theme.dividerColor,
                  width: 1.0,
                ),
              )
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 25,
            child: GestureDetector(
              onTap: onLeftTap ?? () => AppRouter.pop(context),
              behavior: HitTestBehavior.opaque,
              child: Container(
                alignment: Alignment.centerLeft,
                padding: EdgeInsets.only(left: AppConstants.gap16Px.w),
                child: leftIcon ??
                    Icon(
                      Icons.arrow_back_ios,
                      size: 20.d,
                      color: theme.subText,
                    ),
              ),
            ),
          ),
          Expanded(
            flex: 50,
            child: Container(
              alignment: Alignment.center,
              child: title != null
                  ? TranslatedText(
                      title!,
                      style: TextStyle(
                        fontSize: AppConstants.font16Px.f,
                        fontWeight: FontWeight.bold,
                        color: titleColor ?? theme.primaryText,
                      ),
                    )
                  : null,
            ),
          ),
          Expanded(
            flex: 25,
            child: GestureDetector(
              onTap: onRightTap,
              behavior: HitTestBehavior.opaque,
              child: Container(
                alignment: Alignment.centerRight,
                padding: EdgeInsets.only(right: AppConstants.gap16Px.w),
                child: rightAction,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(44.h);
}
