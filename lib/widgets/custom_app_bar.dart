import 'package:flutter/material.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/extensions/context.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? leftIcon;
  final Widget? title;
  final Widget? rightAction;
  final VoidCallback? onLeftTap;
  final VoidCallback? onRightTap;

  const CustomAppBar({
    super.key,
    this.leftIcon,
    this.title,
    this.rightAction,
    this.onLeftTap,
    this.onRightTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: preferredSize.height,
      decoration: BoxDecoration(
        color: context.theme.surface,
        border: Border(
          bottom: BorderSide(
            color: context.theme.dividerColor,
            width: 1.0,
          ),
        ),
      ),
      child: Row(
        children: [
          // Left Section (25%)
          Expanded(
            flex: 25,
            child: GestureDetector(
              onTap: onLeftTap,
              behavior: HitTestBehavior.opaque,
              child: Container(
                alignment: Alignment.centerLeft,
                padding: EdgeInsets.only(left: AppConstants.gap16Px.w),
                child: leftIcon ??
                    Icon(
                      Icons.arrow_back_ios,
                      size: 26.d,
                      color: context.theme.subText,
                    ),
              ),
            ),
          ),
          // Center Section (50%)
          Expanded(
            flex: 50,
            child: Container(
              alignment: Alignment.center,
              child: title,
            ),
          ),
          // Right Section (25%)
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
