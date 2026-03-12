import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/extensions/double.dart';
import '../core/extensions/int.dart';
import '../viewmodels/providers/theme_provider.dart';
import 'custom_button.dart';

class ActionInputTile extends StatelessWidget {
  const ActionInputTile({
    super.key,
    required this.controller,
    required this.hintText,
    required this.actionText,
    this.focusNode,
    this.onActionPressed,
    this.onAttachmentPressed,
    this.topChildren = const [],
    this.maxLines = 3,
    this.minLines = 1,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hintText;
  final String actionText;
  final VoidCallback? onActionPressed;
  final VoidCallback? onAttachmentPressed;
  final List<Widget> topChildren;
  final int minLines;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.dividerColor),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...topChildren,
          TextField(
            controller: controller,
            focusNode: focusNode,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            minLines: minLines,
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                color: theme.inputHint,
                fontSize: AppConstants.font14Px,
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppConstants.gap16Px.w,
                vertical: AppConstants.gap12Px.h,
              ),
            ),
            style: TextStyle(
              color: theme.primaryText,
              fontSize: AppConstants.font14Px.f,
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: AppConstants.gap8Px.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: onAttachmentPressed,
                  icon: Icon(
                    Icons.image,
                    size: 24.d,
                    color: onAttachmentPressed == null
                        ? theme.primary.withAlpha(100)
                        : theme.primary,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.transparent,
                  ),
                ),
                CustomButton(
                  text: actionText,
                  onPressed: onActionPressed,
                  width: null,
                  height: 32.h,
                  padding: EdgeInsets.symmetric(
                    horizontal: AppConstants.gap20Px.w,
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusMax),
                  textStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: AppConstants.font14Px.f,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: MediaQuery.paddingOf(context).bottom / 2),
        ],
      ),
    );
  }
}
