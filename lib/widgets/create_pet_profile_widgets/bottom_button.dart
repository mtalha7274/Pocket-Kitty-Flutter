import 'package:flutter/material.dart';
import '../../config/theme/base.dart';
import '../../config/theme/fonts.dart';
import '../../core/constants/app_constants.dart';
import '../../core/extensions/double.dart';
import '../translated_text.dart';

class CreatePetProfileButton extends StatelessWidget {
  final BaseTheme theme;
  final String text;
  final VoidCallback? onPressed;
  final bool isSecondary;

  const CreatePetProfileButton({
    super.key,
    required this.theme,
    required this.text,
    this.onPressed,
    this.isSecondary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.gap20Px.w,
        vertical: AppConstants.gap8Px.h,
      ),
      child: SizedBox(
        width: double.infinity,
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
            disabledBackgroundColor: theme.primary.withOpacity(0.3),
            disabledForegroundColor: theme.onPrimary.withOpacity(0.6),
          ),
          child: TranslatedText(text),
        ),
      ),
    );
  }
}
