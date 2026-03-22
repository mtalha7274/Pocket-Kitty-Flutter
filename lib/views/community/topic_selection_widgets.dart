import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/utils/topic_post_count_format.dart';
import '../../models/post_topic_model.dart';
import '../../widgets/translated_text.dart';

class TopicSelectionSectionTitle extends StatelessWidget {
  const TopicSelectionSectionTitle({
    super.key,
    required this.theme,
    required this.titleKey,
  });

  final BaseTheme theme;
  final String titleKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppConstants.gap12Px.h),
      child: TranslatedText(
        titleKey,
        style: TextStyle(
          color: theme.primaryText,
          fontSize: AppConstants.font20Px.f,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class TopicSelectionEmptyState extends StatelessWidget {
  const TopicSelectionEmptyState({
    super.key,
    required this.theme,
    required this.messageKey,
  });

  final BaseTheme theme;
  final String messageKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: AppConstants.gap24Px.h),
      child: TranslatedText(
        messageKey,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: theme.subText,
          fontSize: AppConstants.font14Px.f,
        ),
      ),
    );
  }
}

class TopicSelectionTopicRow extends StatelessWidget {
  const TopicSelectionTopicRow({
    super.key,
    required this.theme,
    required this.topic,
    required this.onTap,
    this.showDivider = true,
    this.showTrailingSelectionIndicator = false,
  });

  final BaseTheme theme;
  final PostTopicModel topic;
  final VoidCallback onTap;
  final bool showDivider;
  final bool showTrailingSelectionIndicator;

  @override
  Widget build(BuildContext context) {
    final description = topic.description?.trim();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: AppConstants.gap16Px.h,
          ),
          decoration: BoxDecoration(
            border: showDivider
                ? Border(
                    bottom: BorderSide(
                      color: theme.dividerColor.withAlpha(70),
                    ),
                  )
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: topic.name,
                            style: TextStyle(
                              color: theme.primaryText,
                              fontSize: AppConstants.font14Px.f,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (topic.isOfficial)
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: EdgeInsets.only(
                                  left: AppConstants.gap4Px.w,
                                ),
                                child: Icon(
                                  Icons.verified,
                                  size: 18.d,
                                  color: theme.primary,
                                ),
                              ),
                            ),
                          TextSpan(
                            text: ' • ',
                            style: TextStyle(
                              color: theme.subText,
                              fontSize: AppConstants.font12Px.f,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          TextSpan(
                            text: ViewConstants.topicPostCount.tr(
                              args: [
                                formatTopicPostCountValue(topic.postCount)
                              ],
                            ),
                            style: TextStyle(
                              color: theme.subText,
                              fontSize: AppConstants.font12Px.f,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (showTrailingSelectionIndicator) ...[
                    Gap(AppConstants.gap8Px.w),
                    Icon(
                      Icons.check_rounded,
                      size: 22.d,
                      color: theme.primary,
                    ),
                  ],
                ],
              ),
              if (description != null && description.isNotEmpty) ...[
                Gap(AppConstants.gap4Px.h),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.subText,
                    fontSize: AppConstants.font12Px.f,
                    fontWeight: FontWeight.w400,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
