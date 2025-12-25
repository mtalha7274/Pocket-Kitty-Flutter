import 'package:flutter/material.dart';
import 'package:pet_assistant/core/extensions/context.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import '../config/theme/fonts.dart';
import '../core/constants/app_constants.dart';
import 'translated_text.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isSecondary;

  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isSecondary = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap4Px.w),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isSecondary ? theme.dividerColor : theme.primary,
          foregroundColor: isSecondary ? theme.primaryText : theme.onPrimary,
          padding: EdgeInsets.symmetric(vertical: AppConstants.gap16Px.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: isSecondary ? 0 : 4,
          shadowColor: isSecondary ? Colors.transparent : theme.buttonShadow,
          textStyle: AppFonts.buttonText(),
          disabledBackgroundColor: theme.primary.withAlpha(77),
          disabledForegroundColor: theme.onPrimary.withAlpha(153),
        ),
        child: TranslatedText(text),
      ),
    );
  }
}
