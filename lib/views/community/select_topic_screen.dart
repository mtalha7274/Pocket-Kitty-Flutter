import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/resources/data_state.dart';
import '../../data/repositories/local/posts/topics_local_repo.dart';
import '../../data/repositories/remote/post_topic/post_topics_repo.dart';
import '../../injection_container.dart';
import '../../models/post_topic_model.dart';
import '../../models/select_topic_result.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_field.dart';
import '../../widgets/translated_text.dart';
import '../mixins/search_debounce_mixin.dart';
import 'create_topic_screen.dart';
import 'recent_topics_screen.dart';
import 'topic_selection_widgets.dart';

class SelectTopicScreen extends StatefulWidget {
  const SelectTopicScreen({super.key, this.allowPickAll = false});

  final bool allowPickAll;

  @override
  State<SelectTopicScreen> createState() => _SelectTopicScreenState();
}

class _SelectTopicScreenState extends State<SelectTopicScreen>
    with SearchDebounceMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final TopicsLocalRepo _topicsLocalRepo;
  late final TopicsRemoteRepo _topicsRemoteRepo;

  final List<PostTopicModel> _searchResults = [];
  List<PostTopicModel> _trendingTopics = [];

  String _searchQuery = '';
  String? _trendingErrorText;
  String? _searchErrorText;
  bool _isLoadingTrending = false;
  bool _isSearching = false;
  bool _isLoadingMoreSearchResults = false;
  bool _hasMoreSearchResults = false;
  int _activeSearchToken = 0;

  static const double _loadMoreThreshold = 200;

  @override
  void initState() {
    super.initState();
    _topicsLocalRepo = sl<TopicsLocalRepo>();
    _topicsRemoteRepo = sl<TopicsRemoteRepo>();
    _scrollController.addListener(_onScroll);
    _loadTrendingTopics();
  }

  @override
  void dispose() {
    disposeSearchDebounce();
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadTrendingTopics() async {
    final cachedTopics = _topicsLocalRepo.getTrendingTopics();
    final visitCount = _topicsLocalRepo.getTrendingTopicsVisitCount();

    setState(() {
      _trendingTopics = cachedTopics;
      _trendingErrorText = null;
      _isLoadingTrending = cachedTopics.isEmpty;
    });

    unawaited(_topicsLocalRepo.incrementTrendingTopicsVisitCount());

    if (cachedTopics.isNotEmpty) {
      if (visitCount >= 1) {
        unawaited(_refreshTrendingTopicsSilently());
      }
      return;
    }

    final result = await _topicsRemoteRepo.getTrendingTopics();
    if (!mounted) return;

    if (result is DataSuccess<List<PostTopicModel>>) {
      final topics = result.data ?? <PostTopicModel>[];
      setState(() {
        _trendingTopics = topics;
        _trendingErrorText = null;
        _isLoadingTrending = false;
      });
      unawaited(_topicsLocalRepo.saveTrendingTopics(topics));
      return;
    }

    if (result is DataFailed<List<PostTopicModel>>) {
      setState(() {
        _trendingTopics = [];
        _trendingErrorText = result.error;
        _isLoadingTrending = false;
      });
      return;
    }

    setState(() {
      _trendingTopics = [];
      _trendingErrorText = ViewConstants.somethingWentWrong.tr();
      _isLoadingTrending = false;
    });
  }

  Future<void> _refreshTrendingTopicsSilently() async {
    final result = await _topicsRemoteRepo.getTrendingTopics();
    if (result is DataSuccess<List<PostTopicModel>> && result.data != null) {
      await _topicsLocalRepo.saveTrendingTopics(result.data!);
    }
  }

  Future<void> _openCreateTopic() async {
    final created = await AppRouter.push<PostTopicModel>(
      context,
      const CreateTopicScreen(),
    );
    if (!mounted) return;
    if (created != null) {
      await _topicsLocalRepo.saveRecentSelection(created);
      if (!mounted) return;
      AppRouter.pop(context, SelectTopicResultTopic(created));
    }
  }

  Future<void> _openRecentSelections() async {
    final result = await AppRouter.push<SelectTopicResult?>(
      context,
      const RecentTopicsScreen(),
    );
    if (!mounted) return;
    setState(() {});
    if (result == null) return;
    AppRouter.pop(context, result);
  }

  Future<void> _selectTopic(PostTopicModel topic) async {
    await _topicsLocalRepo.saveRecentSelection(topic);
    if (!mounted) return;
    AppRouter.pop(context, SelectTopicResultTopic(topic));
  }

  void _onSearchChanged(String value) {
    final query = value.trim();
    cancelSearchDebounce();

    final token = ++_activeSearchToken;

    setState(() {
      _searchQuery = query;
      _searchErrorText = null;
      _isLoadingMoreSearchResults = false;
      _searchResults.clear();
      _hasMoreSearchResults = false;
      _isSearching = query.isNotEmpty;
    });

    if (query.isEmpty) {
      return;
    }

    scheduleSearchDebounce(
      () => _runInitialSearch(
        query: query,
        token: token,
      ),
    );
  }

  Future<void> _retrySearch() async {
    final query = _searchQuery;
    if (query.isEmpty) {
      return;
    }

    final token = ++_activeSearchToken;
    setState(() {
      _searchErrorText = null;
      _searchResults.clear();
      _hasMoreSearchResults = false;
      _isSearching = true;
    });

    await _runInitialSearch(query: query, token: token);
  }

  Future<void> _runInitialSearch({
    required String query,
    required int token,
  }) async {
    final result = await _topicsRemoteRepo.searchTopics(query: query);
    if (!mounted || token != _activeSearchToken) return;

    if (result is DataSuccess<List<PostTopicModel>>) {
      final topics = result.data ?? <PostTopicModel>[];
      setState(() {
        _searchResults
          ..clear()
          ..addAll(topics);
        _searchErrorText = null;
        _isSearching = false;
        _hasMoreSearchResults =
            topics.length == TopicsRemoteRepo.searchPageSize &&
                _canPaginateAfter(_lastTopic(topics));
      });
      return;
    }

    if (result is DataFailed<List<PostTopicModel>>) {
      setState(() {
        _searchResults.clear();
        _searchErrorText = result.error;
        _isSearching = false;
        _hasMoreSearchResults = false;
      });
      return;
    }

    setState(() {
      _searchResults.clear();
      _searchErrorText = ViewConstants.somethingWentWrong.tr();
      _isSearching = false;
      _hasMoreSearchResults = false;
    });
  }

  void _onScroll() {
    if (_searchQuery.isEmpty || !_scrollController.hasClients) {
      return;
    }

    if (_scrollController.position.extentAfter > _loadMoreThreshold) {
      return;
    }

    unawaited(_loadMoreSearchResults());
  }

  Future<void> _loadMoreSearchResults() async {
    if (_isSearching ||
        _isLoadingMoreSearchResults ||
        !_hasMoreSearchResults ||
        _searchResults.isEmpty) {
      return;
    }

    final lastTopic = _lastTopic(_searchResults);
    final cursorCreatedAt = lastTopic?.createdAt;
    if (lastTopic == null || cursorCreatedAt == null) {
      setState(() {
        _hasMoreSearchResults = false;
      });
      return;
    }

    final token = _activeSearchToken;
    setState(() {
      _isLoadingMoreSearchResults = true;
    });

    final result = await _topicsRemoteRepo.searchTopics(
      query: _searchQuery,
      cursorPostCount: lastTopic.postCount,
      cursorCreatedAt: cursorCreatedAt,
    );

    if (!mounted || token != _activeSearchToken) return;

    if (result is DataSuccess<List<PostTopicModel>>) {
      final nextTopics = result.data ?? <PostTopicModel>[];
      setState(() {
        _searchResults.addAll(nextTopics);
        _isLoadingMoreSearchResults = false;
        _hasMoreSearchResults =
            nextTopics.length == TopicsRemoteRepo.searchPageSize &&
                _canPaginateAfter(_lastTopic(_searchResults));
      });
      return;
    }

    setState(() {
      _isLoadingMoreSearchResults = false;
    });
  }

  bool _canPaginateAfter(PostTopicModel? topic) {
    return topic?.createdAt != null;
  }

  PostTopicModel? _lastTopic(List<PostTopicModel> topics) {
    if (topics.isEmpty) {
      return null;
    }

    return topics.last;
  }

  bool _isSameTopic(PostTopicModel a, PostTopicModel b) {
    final ai = a.id;
    final bi = b.id;
    if (ai != null && bi != null) {
      return ai == bi;
    }
    return a.slug == b.slug;
  }

  Widget? _searchStatusSuffix(BaseTheme theme) {
    if (!_isSearching || _searchQuery.isEmpty) {
      return null;
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap12Px.w),
      child: SizedBox(
        width: 14.d,
        height: 14.d,
        child: CircularProgressIndicator(
          strokeWidth: 1.5,
          valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
        ),
      ),
    );
  }

  Widget _buildBody(BaseTheme theme) {
    if (_searchQuery.isNotEmpty) {
      return _buildSearchBody(theme);
    }

    if (_isLoadingTrending && _trendingTopics.isEmpty) {
      return Center(
        child: SizedBox(
          width: 24.d,
          height: 24.d,
          child: CircularProgressIndicator(
            color: theme.primary,
            strokeWidth: 2,
          ),
        ),
      );
    }

    if (_trendingErrorText != null && _trendingTopics.isEmpty) {
      return _LoadErrorBody(
        theme: theme,
        messageKey: null,
        messageText: _trendingErrorText,
        onRetry: _loadTrendingTopics,
      );
    }

    return ListView(
      padding: EdgeInsets.only(
        left: AppConstants.gap20Px.w,
        right: AppConstants.gap20Px.w,
        top: AppConstants.gap8Px.h,
        bottom: AppConstants.gap24Px.h,
      ),
      children: [
        Padding(
          padding: EdgeInsets.only(top: AppConstants.gap16Px.h),
          child: TopicSelectionSectionTitle(
            theme: theme,
            titleKey: ViewConstants.trending,
          ),
        ),
        if (_trendingTopics.isEmpty)
          TopicSelectionEmptyState(
            theme: theme,
            messageKey: ViewConstants.noTopicsFound,
          )
        else
          ..._trendingTopics.asMap().entries.map(
                (entry) => TopicSelectionTopicRow(
                  theme: theme,
                  topic: entry.value,
                  onTap: () => _selectTopic(entry.value),
                  showDivider: entry.key != _trendingTopics.length - 1,
                ),
              ),
      ],
    );
  }

  Widget _buildSearchBody(BaseTheme theme) {
    if (_searchErrorText != null && _searchResults.isEmpty && !_isSearching) {
      return _LoadErrorBody(
        theme: theme,
        messageKey: null,
        messageText: _searchErrorText,
        onRetry: _retrySearch,
      );
    }

    if (_isSearching && _searchResults.isEmpty) {
      return Center(
        child: SizedBox(
          width: 24.d,
          height: 24.d,
          child: CircularProgressIndicator(
            color: theme.primary,
            strokeWidth: 2,
          ),
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return ListView(
        padding: EdgeInsets.only(
          left: AppConstants.gap20Px.w,
          right: AppConstants.gap20Px.w,
          top: AppConstants.gap16Px.h,
          bottom: AppConstants.gap24Px.h,
        ),
        children: [
          TopicSelectionEmptyState(
            theme: theme,
            messageKey: ViewConstants.noTopicsFound,
          ),
        ],
      );
    }

    final footerCount = _isLoadingMoreSearchResults ? 1 : 0;
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.only(
        left: AppConstants.gap20Px.w,
        right: AppConstants.gap20Px.w,
        top: AppConstants.gap8Px.h,
        bottom: AppConstants.gap24Px.h,
      ),
      itemCount: _searchResults.length + footerCount,
      itemBuilder: (context, index) {
        if (index >= _searchResults.length) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: AppConstants.gap16Px.h),
            child: Center(
              child: SizedBox(
                width: 20.d,
                height: 20.d,
                child: CircularProgressIndicator(
                  color: theme.primary,
                  strokeWidth: 2,
                ),
              ),
            ),
          );
        }

        final topic = _searchResults[index];
        return TopicSelectionTopicRow(
          theme: theme,
          topic: topic,
          onTap: () => _selectTopic(topic),
          showDivider: index != _searchResults.length - 1 || footerCount > 0,
        );
      },
    );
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
                left: AppConstants.gap20Px.w,
                right: AppConstants.gap20Px.w,
                top: AppConstants.gap16Px.h,
              ),
              child: CustomField(
                variant: CustomFieldVariant.search,
                controller: _searchController,
                theme: theme,
                hintText: ViewConstants.searchTopicsHint,
                onChanged: _onSearchChanged,
                onClear: () => _onSearchChanged(''),
                searchStatusSuffix: _searchStatusSuffix(theme),
              ),
            ),
            if (widget.allowPickAll)
              Padding(
                padding: EdgeInsets.only(
                  left: AppConstants.gap20Px.w,
                  right: AppConstants.gap20Px.w,
                  top: AppConstants.gap12Px.h,
                ),
                child: _AllTopicsFilterRow(theme: theme),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_searchQuery.isEmpty)
                  Selector<CommunityFeedViewModel, PostTopicModel?>(
                    selector: (_, vm) => vm.selectedTopic,
                    builder: (context, feedSelected, _) {
                      final recent = _topicsLocalRepo.getRecentSelections();
                      if (recent.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      final topic = recent.first;
                      final showTick = feedSelected != null &&
                          _isSameTopic(feedSelected, topic);
                      return Padding(
                        padding: EdgeInsets.only(
                          left: AppConstants.gap20Px.w,
                          right: AppConstants.gap20Px.w,
                          top: AppConstants.gap12Px.h,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TopicSelectionSectionTitle(
                              theme: theme,
                              titleKey: ViewConstants.topicSelectedSectionTitle,
                            ),
                            TopicSelectionTopicRow(
                              theme: theme,
                              topic: topic,
                              onTap: () => _selectTopic(topic),
                              showDivider: false,
                              showTrailingSelectionIndicator: showTick,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                if (_topicsLocalRepo.getRecentSelections().isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(
                      left: AppConstants.gap20Px.w,
                      right: AppConstants.gap20Px.w,
                      top: AppConstants.gap12Px.h,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Material(
                        color: theme.inputBackground,
                        borderRadius:
                            BorderRadius.circular(AppConstants.radiusMax),
                        child: InkWell(
                          onTap: _openRecentSelections,
                          borderRadius:
                              BorderRadius.circular(AppConstants.radiusMax),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppConstants.gap14Px.w,
                              vertical: AppConstants.gap10Px.h,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.history_rounded,
                                  size: 18.d,
                                  color: theme.subText,
                                ),
                                Gap(AppConstants.gap8Px.w),
                                TranslatedText(
                                  ViewConstants.recentSelections,
                                  style: TextStyle(
                                    color: theme.primaryText,
                                    fontSize: AppConstants.font14Px.f,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: _buildBody(theme),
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

class _AllTopicsFilterRow extends StatelessWidget {
  const _AllTopicsFilterRow({required this.theme});

  final BaseTheme theme;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => AppRouter.pop(context, SelectTopicResultAll()),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: AppConstants.gap14Px.h,
          ),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: theme.dividerColor.withAlpha(70),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: TranslatedText(
                  ViewConstants.allPosts,
                  style: TextStyle(
                    color: theme.primaryText,
                    fontSize: AppConstants.font14Px.f,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                Icons.public_rounded,
                size: 16.d,
                color: theme.subText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
