import 'package:flutter/material.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:provider/provider.dart';
import '../config/theme/fonts.dart';
import '../core/constants/app_constants.dart';
import '../viewmodels/providers/theme_provider.dart';
import 'translated_text.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isSecondary;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final TextStyle? textStyle;
  final BorderRadiusGeometry? borderRadius;
  final bool isLoading;
  final bool enabled;

  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isSecondary = false,
    this.width = double.infinity,
    this.height,
    this.padding,
    this.textStyle,
    this.borderRadius,
    this.isLoading = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final effectiveOnPressed = enabled ? onPressed : null;
    final isDisabled = effectiveOnPressed == null || isLoading;
    final foregroundColor = isSecondary ? theme.primaryText : theme.onPrimary;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: isDisabled ? 0.82 : 1,
      child: Container(
        height: height,
        width: width,
        padding: EdgeInsets.symmetric(horizontal: AppConstants.gap4Px.w),
        child: ElevatedButton(
          onPressed: isDisabled ? null : effectiveOnPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: isSecondary ? theme.dividerColor : theme.primary,
            foregroundColor: foregroundColor,
            padding: padding ??
                EdgeInsets.symmetric(vertical: AppConstants.gap16Px.h),
            shape: RoundedRectangleBorder(
              borderRadius: borderRadius ?? BorderRadius.circular(99),
            ),
            elevation: isSecondary ? 0 : 4,
            shadowColor: isSecondary ? Colors.transparent : theme.buttonShadow,
            textStyle:
                textStyle ?? AppFonts.boldText.copyWith(color: theme.onPrimary),
            disabledBackgroundColor: theme.primary.withAlpha(77),
            disabledForegroundColor: theme.onPrimary.withAlpha(153),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading) ...[
                SizedBox(
                  width: 16.d,
                  height: 16.d,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
                  ),
                ),
                SizedBox(width: AppConstants.gap8Px.w),
              ],
              TranslatedText(
                text,
                style: textStyle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
