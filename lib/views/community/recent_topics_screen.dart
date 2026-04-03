import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/router/app_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../data/repositories/local/posts/topics_local_repo.dart';
import '../../injection_container.dart';
import '../../models/post_topic_model.dart';
import '../../models/select_topic_result.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_field.dart';
import 'topic_selection_widgets.dart';

class RecentTopicsScreen extends StatefulWidget {
  const RecentTopicsScreen({super.key});

  @override
  State<RecentTopicsScreen> createState() => _RecentTopicsScreenState();
}

class _RecentTopicsScreenState extends State<RecentTopicsScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final TopicsLocalRepo _topicsLocalRepo;
  late final List<PostTopicModel> _recentTopics;

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _topicsLocalRepo = sl<TopicsLocalRepo>();
    _recentTopics = _topicsLocalRepo.getRecentSelections();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<PostTopicModel> get _filteredTopics {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return _recentTopics;
    }

    return _recentTopics
        .where((topic) => topic.name.toLowerCase().contains(query))
        .toList(growable: false);
  }

  Future<void> _selectTopic(PostTopicModel topic) async {
    await _topicsLocalRepo.saveRecentSelection(topic);
    if (!mounted) return;
    AppRouter.pop(context, SelectTopicResultTopic(topic));
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final filteredTopics = _filteredTopics;
    final emptyMessageKey = _recentTopics.isEmpty
        ? ViewConstants.noRecentSelectionsYet
        : ViewConstants.noTopicsFound;

    return Scaffold(
      backgroundColor: theme.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CustomAppBar(
              title: ViewConstants.recentSelections,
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
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.trim();
                  });
                },
                onClear: () {
                  setState(() {
                    _searchQuery = '';
                  });
                },
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.only(
                  left: AppConstants.gap20Px.w,
                  right: AppConstants.gap20Px.w,
                  top: AppConstants.gap16Px.h,
                  bottom: AppConstants.gap24Px.h,
                ),
                children: [
                  if (filteredTopics.isEmpty)
                    TopicSelectionEmptyState(
                      theme: theme,
                      messageKey: emptyMessageKey,
                    )
                  else
                    ...filteredTopics.asMap().entries.map(
                          (entry) => TopicSelectionTopicRow(
                            theme: theme,
                            topic: entry.value,
                            onTap: () => _selectTopic(entry.value),
                            showDivider: entry.key != filteredTopics.length - 1,
                          ),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
