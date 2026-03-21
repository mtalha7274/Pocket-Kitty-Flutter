import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/translated_text.dart';

class PostTopicPickerRow extends StatelessWidget {
  const PostTopicPickerRow({
    super.key,
    required this.theme,
    required this.isLoading,
    required this.primaryLabel,
    required this.primaryUsesMutedStyle,
    required this.onTap,
  });

  final BaseTheme theme;
  final bool isLoading;
  final String primaryLabel;
  final bool primaryUsesMutedStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SizedBox(
        height: 54.h,
        child: Center(
          child: SizedBox(
            width: 20.d,
            height: 20.d,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: theme.primary,
            ),
          ),
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppConstants.radius16Px),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.gap16Px.w,
            vertical: AppConstants.gap12Px.h,
          ),
          decoration: BoxDecoration(
            color: theme.inputBackground,
            border: Border(
              top: BorderSide(color: theme.dividerColor),
              bottom: BorderSide(color: theme.dividerColor),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.tag_outlined,
                color: theme.subText,
                size: 22.d,
              ),
              SizedBox(width: AppConstants.gap12Px.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TranslatedText(
                      ViewConstants.communityTopicLabel,
                      style: TextStyle(
                        color: theme.subText,
                        fontSize: AppConstants.font12Px.f,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Gap(AppConstants.gap4Px.h),
                    Text(
                      primaryLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: primaryUsesMutedStyle
                            ? theme.inputHint
                            : theme.primaryText,
                        fontSize: AppConstants.font14Px.f,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.subText,
                size: 22.d,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
