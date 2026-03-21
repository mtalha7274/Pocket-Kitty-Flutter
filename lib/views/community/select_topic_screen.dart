import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/utils/topic_post_count_format.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/models/post_topic_model.dart';
import 'package:pet_assistant/models/select_topic_result.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/viewmodels/topics_view_model.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/custom_button.dart';
import 'package:pet_assistant/widgets/custom_field.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';

import 'create_topic_screen.dart';

class SelectTopicScreen extends StatefulWidget {
  const SelectTopicScreen({super.key, this.allowPickAll = false});

  final bool allowPickAll;

  @override
  State<SelectTopicScreen> createState() => _SelectTopicScreenState();
}

class _SelectTopicScreenState extends State<SelectTopicScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final TopicsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = TopicsViewModel();
    _searchController.addListener(() => setState(() {}));
    _loadTopics();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTopics() async {
    await _viewModel.loadTopics(
      onPhase: () {
        if (mounted) setState(() {});
      },
    );
  }

  Future<void> _openCreateTopic() async {
    final created = await AppRouter.push<PostTopicModel>(
      context,
      const CreateTopicScreen(),
    );
    if (!mounted) return;
    if (created != null) {
      AppRouter.pop(context, SelectTopicResultTopic(created));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: theme.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomAppBar(
              title: ViewConstants.selectTopic,
              rightAction: TranslatedText(
                ViewConstants.createTopicTrailing,
                style: TextStyle(
                  fontSize: AppConstants.font16Px.f,
                  fontWeight: FontWeight.w600,
                  color: theme.primary,
                ),
              ),
              onRightTap: _openCreateTopic,
            ),
            Padding(
              padding: EdgeInsets.only(
                left: AppConstants.gap16Px.w,
                right: AppConstants.gap16Px.w,
                top: AppConstants.gap16Px.h,
              ),
              child: CustomField(
                variant: CustomFieldVariant.search,
                controller: _searchController,
                theme: theme,
                hintText: ViewConstants.searchTopicsHint,
              ),
            ),
            Expanded(
              child: _viewModel.isLoadingTopics
                  ? Center(
                      child: SizedBox(
                        width: 24.d,
                        height: 24.d,
                        child: CircularProgressIndicator(
                          color: theme.primary,
                          strokeWidth: 2,
                        ),
                      ),
                    )
                  : _viewModel.topicsLoadErrorKey != null ||
                          _viewModel.topicsLoadErrorText != null
                      ? _LoadErrorBody(
                          theme: theme,
                          messageKey: _viewModel.topicsLoadErrorKey,
                          messageText: _viewModel.topicsLoadErrorText,
                          onRetry: _loadTopics,
                        )
                      : _TopicListBody(
                          theme: theme,
                          allowPickAll: widget.allowPickAll,
                          filteredTopics:
                              _viewModel.filteredTopics(_searchController.text),
                          searchQuery: _searchController.text.trim(),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadErrorBody extends StatelessWidget {
  const _LoadErrorBody({
    required this.theme,
    required this.messageKey,
    required this.messageText,
    required this.onRetry,
  });

  final BaseTheme theme;
  final String? messageKey;
  final String? messageText;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      color: theme.subText,
      fontSize: AppConstants.font14Px.f,
    );
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppConstants.gap24Px.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (messageKey != null)
              TranslatedText(
                messageKey!,
                textAlign: TextAlign.center,
                style: textStyle,
              )
            else
              Text(
                messageText ?? '',
                textAlign: TextAlign.center,
                style: textStyle,
              ),
            Gap(AppConstants.gap16Px.h),
            CustomButton(
              text: ViewConstants.retry,
              onPressed: onRetry,
              width: 200.w,
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicListBody extends StatelessWidget {
  const _TopicListBody({
    required this.theme,
    required this.allowPickAll,
    required this.filteredTopics,
    required this.searchQuery,
  });

  final BaseTheme theme;
  final bool allowPickAll;
  final List<PostTopicModel> filteredTopics;
  final String searchQuery;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      if (allowPickAll && searchQuery.isEmpty)
        _AllTopicsFilterRow(theme: theme),
      if (filteredTopics.isEmpty && searchQuery.isNotEmpty)
        TranslatedText(
          ViewConstants.noTopicsMatchSearch,
          style: TextStyle(
            color: theme.subText,
            fontSize: AppConstants.font14Px.f,
          ),
        )
      else
        ...filteredTopics.map(
          (topic) => _TopicRow(theme: theme, topic: topic),
        ),
    ];

    return ListView(
      padding: EdgeInsets.only(
        left: AppConstants.gap20Px.w,
        right: AppConstants.gap20Px.w,
        top: AppConstants.gap16Px.h,
        bottom: AppConstants.gap24Px.h,
      ),
      children: children,
    );
  }
}

class _AllTopicsFilterRow extends StatelessWidget {
  const _AllTopicsFilterRow({required this.theme});

  final BaseTheme theme;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => AppRouter.pop(context, SelectTopicResultAll()),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: AppConstants.gap12Px.h,
          ),
          child: Row(
            children: [
              Expanded(
                child: TranslatedText(
                  ViewConstants.allPosts,
                  style: TextStyle(
                    color: theme.primaryText,
                    fontSize: AppConstants.font14Px.f,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({
    required this.theme,
    required this.topic,
  });

  final BaseTheme theme;
  final PostTopicModel topic;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => AppRouter.pop(context, SelectTopicResultTopic(topic)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: AppConstants.gap16Px.h,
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
                          TextSpan(
                            text: ' • ',
                            style: TextStyle(
                              color: theme.subText,
                              fontSize: AppConstants.font12Px.f,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          TextSpan(
                            text: ViewConstants.topicPostCount.tr(args: [
                              formatTopicPostCountValue(topic.postCount),
                            ]),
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
                  if (topic.isOfficial) ...[
                    SizedBox(width: AppConstants.gap8Px.w),
                    Icon(
                      Icons.verified,
                      size: 18.d,
                      color: theme.primary,
                    ),
                  ],
                ],
              ),
              if (topic.description != null &&
                  topic.description!.trim().isNotEmpty) ...[
                Gap(AppConstants.gap4Px.h),
                Text(
                  topic.description!.trim(),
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
