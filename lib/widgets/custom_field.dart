import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';

enum CustomFieldVariant { standard, search, outlined }

class CustomField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final BaseTheme theme;
  final CustomFieldVariant variant;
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
  final EdgeInsetsGeometry? contentPadding;
  final double? maxWidth;
  final bool autofocus;
  final TapRegionCallback? onTapOutside;
  final VoidCallback? onClear;
  final Widget? searchStatusSuffix;
  final bool showSearchClearButton;

  const CustomField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.theme,
    this.variant = CustomFieldVariant.standard,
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
    this.autofocus = false,
    this.onTapOutside,
    this.onClear,
    this.searchStatusSuffix,
    this.showSearchClearButton = true,
  });

  @override
  Widget build(BuildContext context) {
    if (variant == CustomFieldVariant.standard) {
      return _buildStandardField();
    }
    return _buildSearchField(
      context,
      showSearchAffixes: variant == CustomFieldVariant.search,
    );
  }

  Widget _buildSearchField(
    BuildContext context, {
    required bool showSearchAffixes,
  }) {
    final isMultiline = maxLines > 1;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      onChanged: onChanged,
      maxLines: maxLines,
      minLines: minLines,
      maxLength: maxLength,
      keyboardType: textInputType,
      textCapitalization: textCapitalization,
      textAlign: textAlign,
      textAlignVertical:
          isMultiline ? TextAlignVertical.top : TextAlignVertical.center,
      onTapOutside: onTapOutside ??
          (event) {
            FocusScope.of(context).unfocus();
          },
      decoration: InputDecoration(
        hintText: hintText.tr(),
        hintStyle: TextStyle(
          color: theme.inputHint,
          fontSize: AppConstants.font14Px.f,
          fontWeight: FontWeight.w500,
        ),
        errorText: errorText,
        prefixIcon: showSearchAffixes
            ? Icon(
                Icons.search,
                color: theme.subText,
                size: 20.d,
              )
            : null,
        suffixIcon: showSearchAffixes
            ? ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, child) {
                  if (value.text.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  final children = <Widget>[
                    if (searchStatusSuffix != null) searchStatusSuffix!,
                    if (showSearchClearButton)
                      IconButton(
                        icon: Icon(
                          Icons.clear,
                          color: theme.iconColor,
                          size: 18.d,
                        ),
                        onPressed: () {
                          controller.clear();
                          focusNode?.unfocus();
                          onClear?.call();
                        },
                      ),
                  ];
                  if (children.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: children,
                  );
                },
              )
            : null,
        suffixIconConstraints: suffixIconConstraints ??
            (showSearchAffixes
                ? BoxConstraints(
                    minWidth: 0,
                    minHeight: 48.d,
                  )
                : null),
        filled: true,
        fillColor: theme.inputBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radius16Px),
          borderSide: BorderSide(
            color: theme.dividerColor,
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radius16Px),
          borderSide: BorderSide(
            color: theme.dividerColor,
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radius16Px),
          borderSide: BorderSide(
            color: theme.primary,
            width: 1,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radius16Px),
          borderSide: BorderSide(
            color: theme.critical,
            width: 1,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radius16Px),
          borderSide: BorderSide(
            color: theme.critical,
            width: 1,
          ),
        ),
        contentPadding: contentPadding ??
            EdgeInsets.symmetric(
              horizontal: AppConstants.gap16Px.w,
              vertical: AppConstants.gap12Px.h,
            ),
        isDense: showSearchAffixes ? true : !isMultiline,
      ),
      style: TextStyle(
        color: theme.primaryText,
        fontSize: AppConstants.font14Px.f,
      ),
    );
  }

  Widget _buildStandardField() {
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
          contentPadding: contentPadding ?? EdgeInsets.all(15.d),
          errorText: errorText,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radius12Px),
            borderSide: BorderSide(
              color: theme.inputBorder.withAlpha(120),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radius12Px),
            borderSide: BorderSide(
              color: theme.inputBorder.withAlpha(120),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radius12Px),
            borderSide: BorderSide(
              color: theme.primary.withAlpha(128),
              width: 2.w,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radius12Px),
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
