import 'package:flutter/material.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:provider/provider.dart';
import '../config/theme/fonts.dart';
import '../core/constants/app_constants.dart';
import '../core/extensions/int.dart';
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
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;

    return Container(
      height: height ?? 44.h,
      width: width,
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap4Px.w),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isSecondary ? theme.dividerColor : theme.primary,
          foregroundColor: isSecondary ? theme.primaryText : theme.onPrimary,
          padding:
              padding ?? EdgeInsets.symmetric(vertical: AppConstants.gap16Px.h),
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius ?? BorderRadius.circular(12),
          ),
          elevation: isSecondary ? 0 : 4,
          shadowColor: isSecondary ? Colors.transparent : theme.buttonShadow,
          textStyle: textStyle ?? AppFonts.buttonText(),
          disabledBackgroundColor: theme.primary.withAlpha(77),
          disabledForegroundColor: theme.onPrimary.withAlpha(153),
        ),
        child: TranslatedText(
          text,
          style: textStyle,
        ),
      ),
    );
  }
}
