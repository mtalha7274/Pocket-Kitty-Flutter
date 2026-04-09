import 'package:flutter/material.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_constants.dart';
import 'translated_text.dart';

class SlidingToggle extends StatelessWidget {
  final bool isLeftSelected;
  final String leftLabel;
  final String rightLabel;
  final VoidCallback onLeftTap;
  final VoidCallback onRightTap;
  final double? buttonWidth;
  final double? padding;
  final double? height;
  final double? fontSize;

  const SlidingToggle({
    super.key,
    required this.isLeftSelected,
    required this.leftLabel,
    required this.rightLabel,
    required this.onLeftTap,
    required this.onRightTap,
    this.buttonWidth,
    this.padding,
    this.height,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;

    final double effectiveButtonWidth = buttonWidth ?? 70.0.w;
    final double effectivePadding = padding ?? 4.0.w;
    final double effectiveHeight = height ?? 40.0.h;
    final double totalWidth =
        (effectiveButtonWidth * 2) + (effectivePadding * 2);

    return Container(
      width: totalWidth.w,
      padding: EdgeInsets.all(effectivePadding.w),
      decoration: BoxDecoration(
        color: theme.dividerColor.withAlpha(50),
        borderRadius: BorderRadius.circular(AppConstants.radius24Px),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment:
                isLeftSelected ? Alignment.centerLeft : Alignment.centerRight,
            child: Container(
              width: effectiveButtonWidth.w,
              height: effectiveHeight.h,
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(AppConstants.radius24Px),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(10),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLabel(context, theme, leftLabel, isLeftSelected, onLeftTap,
                  effectiveButtonWidth, effectiveHeight, fontSize),
              _buildLabel(context, theme, rightLabel, !isLeftSelected,
                  onRightTap, effectiveButtonWidth, effectiveHeight, fontSize),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(
    BuildContext context,
    BaseTheme theme,
    String text,
    bool isSelected,
    VoidCallback onTap,
    double width,
    double height,
    double? fontSize,
  ) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.translucent,
      child: SizedBox(
        width: width.w,
        height: height.h,
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 250),
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? theme.primaryText : theme.subText,
                  fontSize: fontSize,
                ),
            child: TranslatedText(text),
          ),
        ),
      ),
    );
  }
}
