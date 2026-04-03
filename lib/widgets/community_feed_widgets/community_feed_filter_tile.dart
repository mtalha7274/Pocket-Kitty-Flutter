import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';

class CommunityFeedFilterTile extends StatelessWidget {
  const CommunityFeedFilterTile({
    super.key,
    required this.theme,
    required this.isTopicsLoading,
    required this.topicLabel,
    required this.topicMuted,
    required this.onTopicTap,
    this.showLocationChip = true,
    this.locationLabel,
    this.onLocationTap,
    this.padding,
    this.showBottomBorder = true,
    this.topicChipHasError = false,
  }) : assert(
          !showLocationChip || (locationLabel != null && onLocationTap != null),
        );

  final BaseTheme theme;
  final bool isTopicsLoading;
  final String topicLabel;
  final bool topicMuted;
  final VoidCallback onTopicTap;
  final bool showLocationChip;
  final String? locationLabel;
  final VoidCallback? onLocationTap;
  final EdgeInsetsGeometry? padding;
  final bool showBottomBorder;
  final bool topicChipHasError;

  @override
  Widget build(BuildContext context) {
    final resolvedPadding = padding ??
        EdgeInsets.only(
          left: AppConstants.gap12Px.w,
          right: AppConstants.gap12Px.w,
          bottom: AppConstants.gap8Px.h,
        );

    return Container(
      width: double.infinity,
      padding: resolvedPadding,
      decoration: showBottomBorder
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(color: theme.dividerColor),
              ),
            )
          : null,
      child: Row(
        children: [
          Expanded(
            child: _PostTopicChip(
              theme: theme,
              isLoading: isTopicsLoading,
              label: topicLabel,
              useMutedStyle: topicMuted,
              onTap: onTopicTap,
              hasError: topicChipHasError,
            ),
          ),
          Gap(AppConstants.gap8Px.w),
          Expanded(
            child: showLocationChip
                ? _LocationChip(
                    theme: theme,
                    label: locationLabel!,
                    onTap: onLocationTap!,
                  )
                : const IgnorePointer(
                    child: SizedBox.shrink(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LocationChip extends StatelessWidget {
  const _LocationChip({
    required this.theme,
    required this.label,
    required this.onTap,
  });

  final BaseTheme theme;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusMax),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.gap12Px.w,
            vertical: AppConstants.gap6Px.h,
          ),
          decoration: BoxDecoration(
            color: theme.inputBackground,
            borderRadius: BorderRadius.circular(AppConstants.radiusMax),
            border: Border.all(color: theme.border),
          ),
          child: Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                color: theme.subText,
                size: 18.d,
              ),
              Gap(AppConstants.gap6Px.w),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.primaryText,
                    fontSize: AppConstants.font14Px.f,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Gap(AppConstants.gap4Px.w),
              Icon(
                Icons.expand_more,
                color: theme.subText,
                size: 20.d,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PostTopicChip extends StatelessWidget {
  const _PostTopicChip({
    required this.theme,
    required this.isLoading,
    required this.label,
    required this.useMutedStyle,
    required this.onTap,
    this.hasError = false,
  });

  final BaseTheme theme;
  final bool isLoading;
  final String label;
  final bool useMutedStyle;
  final VoidCallback onTap;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusMax),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.gap12Px.w,
            vertical: AppConstants.gap6Px.h,
          ),
          decoration: BoxDecoration(
            color: theme.inputBackground,
            borderRadius: BorderRadius.circular(AppConstants.radiusMax),
            border: Border.all(
              color: hasError ? theme.critical : theme.border,
            ),
          ),
          child: isLoading
              ? SizedBox(
                  height: 20.d,
                  child: Center(
                    child: SizedBox(
                      width: 18.d,
                      height: 18.d,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.primary,
                      ),
                    ),
                  ),
                )
              : Row(
                  children: [
                    Icon(
                      Icons.tag_outlined,
                      color: theme.subText,
                      size: 18.d,
                    ),
                    Gap(AppConstants.gap6Px.w),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: useMutedStyle
                              ? theme.inputHint
                              : theme.primaryText,
                          fontSize: AppConstants.font14Px.f,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Gap(AppConstants.gap4Px.w),
                    Icon(
                      Icons.expand_more,
                      color: theme.subText,
                      size: 20.d,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
