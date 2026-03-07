import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../config/theme/base.dart';
import '../../config/theme/fonts.dart';
import '../../core/extensions/int.dart';

class CustomField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final BaseTheme theme;
  final FocusNode? focusNode;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final String? errorText;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;
  final TextInputType? textInputType;
  final TextAlign textAlign;
  final Widget? suffixIcon;
  final BoxConstraints? suffixIconConstraints;

  const CustomField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.theme,
    this.focusNode,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.errorText,
    this.textCapitalization = TextCapitalization.none,
    this.onChanged,
    this.textInputType,
    this.textAlign = TextAlign.start,
    this.contentPadding,
    this.maxWidth,
    this.suffixIcon,
    this.suffixIconConstraints,
  });

  final EdgeInsetsGeometry? contentPadding;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth ?? 384.w),
      child: TextField(
        onChanged: onChanged,
        controller: controller,
        focusNode: focusNode,
        maxLines: maxLines,
        minLines: minLines,
        maxLength: maxLength,
        textCapitalization: textCapitalization,
        keyboardType: textInputType,
        textAlign: textAlign,
        style: AppFonts.text,
        decoration: InputDecoration(
          hintText: hintText.tr(),
          hintStyle: AppFonts.inputHint,
          filled: true,
          fillColor: theme.inputBackground,
          contentPadding: contentPadding ?? EdgeInsets.all(15.w),
          errorText: errorText,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: theme.inputBorder.withAlpha(120),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: theme.inputBorder.withAlpha(120),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: theme.primary.withAlpha(128),
              width: 2.w,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: theme.critical,
              width: 2.w,
            ),
          ),
          suffixIcon: suffixIcon,
          suffixIconConstraints: suffixIconConstraints,
        ),
      ),
    );
  }
}
