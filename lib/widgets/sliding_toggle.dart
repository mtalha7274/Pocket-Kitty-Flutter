import 'package:flutter/material.dart';
import 'package:pet_assistant/core/extensions/context.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import '../core/constants/app_constants.dart';
import '../core/extensions/int.dart';
import 'translated_text.dart';

class SlidingToggle extends StatelessWidget {
  final bool isLeftSelected;
  final String leftLabel;
  final String rightLabel;
  final VoidCallback onLeftTap;
  final VoidCallback onRightTap;

  const SlidingToggle({
    super.key,
    required this.isLeftSelected,
    required this.leftLabel,
    required this.rightLabel,
    required this.onLeftTap,
    required this.onRightTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    // Width calculations
    const double buttonWidth = 80.0;
    const double padding = 6.0;
    const double totalWidth = (buttonWidth * 2) + (padding * 2);

    return Container(
      width: totalWidth.w,
      padding: EdgeInsets.all(padding.w),
      decoration: BoxDecoration(
        color: theme.dividerColor.withAlpha(50),
        borderRadius: BorderRadius.circular(AppConstants.radius24Px),
      ),
      child: Stack(
        children: [
          // Animated Background Pill
          AnimatedAlign(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment:
                isLeftSelected ? Alignment.centerLeft : Alignment.centerRight,
            child: Container(
              width: buttonWidth.w,
              height: 38.h, // Adjusted height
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

          // Labels Row
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLabel(
                  context, leftLabel, isLeftSelected, onLeftTap, buttonWidth),
              _buildLabel(context, rightLabel, !isLeftSelected, onRightTap,
                  buttonWidth),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(
    BuildContext context,
    String text,
    bool isSelected,
    VoidCallback onTap,
    double width,
  ) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.translucent,
      child: SizedBox(
        width: width.w,
        height: 38.h,
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 250),
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? context.theme.primaryText
                      : context.theme.subText,
                ),
            child: TranslatedText(text),
          ),
        ),
      ),
    );
  }
}
