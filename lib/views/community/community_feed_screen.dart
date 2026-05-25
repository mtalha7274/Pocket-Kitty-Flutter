import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../config/theme/fonts.dart';
import '../../core/utils/enums.dart';
import '../../models/post_topic_model.dart';
import '../../models/post_models.dart';
import '../chat/chats_listing_screen.dart';
import '../notifications_screen.dart';
import '../settings_screen.dart';
import 'create_post_screen.dart';
import 'select_topic_screen.dart';
import 'package:provider/provider.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/int.dart';
import '../../core/extensions/double.dart';
import '../../core/constants/app_constants.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/notifications_view_model.dart';
import '../../viewmodels/conversations_view_model.dart';
import '../../viewmodels/feed_video_controller.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../models/select_topic_result.dart';
import '../../widgets/community_feed_widgets/community_feed_filter_tile.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/translated_text.dart';
import '../../widgets/community_feed_widgets/post_card.dart';
import '../../widgets/community_feed_widgets/skeleton_post_card.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../core/utils/ui_utils.dart';
import '../sheets/location_type_selection_sheet.dart';

class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen>
    with WidgetsBindingObserver {
  late final NotificationsViewModel _notificationBadgeViewModel;
  late final AuthViewModel _authViewModel;
  late final FeedVideoController _feedVideoController;
  bool _hasLoadedInitialPosts = false;
  bool _isInitialLoad = true;
  bool _hasStartedNotificationBadgeWorker = false;
  bool _isLoadingInitialPosts = false;
  bool _didInitialLoadBeforeAuthReady = false;
  bool _hasRefreshedWithAuthContext = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notificationBadgeViewModel = context.read<NotificationsViewModel>();
    _authViewModel = context.read<AuthViewModel>();
    _feedVideoController = context.read<FeedVideoController>();
    _authViewModel.addListener(_onAuthStateChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndLoadPosts();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _feedVideoController.pauseAll();
    _authViewModel.removeListener(_onAuthStateChanged);
    super.dispose();
  }

  @override
  void deactivate() {
    _feedVideoController.pauseAll();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _feedVideoController.resumeEvaluation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _feedVideoController.pauseAll();
    } else if (state == AppLifecycleState.resumed) {
      _feedVideoController.resumeEvaluation();
    }
  }

  void _onAuthStateChanged() {
    _checkAndLoadPosts();
  }

  void _checkAndLoadPosts() {
    if (!mounted) return;

    final isAuthReady = _authViewModel.authLoadingState == LoadingState.fetched;

    if (isAuthReady && !_hasStartedNotificationBadgeWorker) {
      _hasStartedNotificationBadgeWorker = true;
      _notificationBadgeViewModel.startUnreadBadgeWorker();
    }

    if (_hasLoadedInitialPosts) {
      _refreshWithAuthContextIfNeeded(isAuthReady);
      return;
    }

    _loadInitialPosts(isAuthReady: isAuthReady);
  }

  Future<void> _loadInitialPosts({required bool isAuthReady}) async {
    if (_isLoadingInitialPosts) return;

    _isLoadingInitialPosts = true;
    _didInitialLoadBeforeAuthReady = !isAuthReady;

    final viewModel = context.read<CommunityFeedViewModel>();
    unawaited(viewModel.ensureTopicsLoaded());

    try {
      await viewModel.loadPosts(refresh: true);
      if (!mounted) {
        return;
      }

      setState(() {
        _isInitialLoad = false;
        _hasLoadedInitialPosts = true;
      });
      _refreshWithAuthContextIfNeeded(
        _authViewModel.authLoadingState == LoadingState.fetched,
      );
    } finally {
      _isLoadingInitialPosts = false;
    }
  }

  void _refreshWithAuthContextIfNeeded(bool isAuthReady) {
    if (!isAuthReady ||
        !_didInitialLoadBeforeAuthReady ||
        _hasRefreshedWithAuthContext) {
      return;
    }
    _hasRefreshedWithAuthContext = true;
  }

  Future<void> _onRefresh(CommunityFeedViewModel viewModel) async {
    await viewModel.loadNewPosts(topic: viewModel.selectedTopic);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Consumer<CommunityFeedViewModel>(
          builder: (context, viewModel, child) {
            final authViewModel = context.watch<AuthViewModel>();
            final isAuthLoading =
                authViewModel.authLoadingState == LoadingState.fetching;
            final showInitialLoading = _isInitialLoad ||
                (isAuthLoading && viewModel.posts.isEmpty) ||
                (viewModel.isLoading && viewModel.posts.isEmpty);

            return RefreshIndicator(
              onRefresh: () => _onRefresh(viewModel),
              child: NestedScrollView(
                floatHeaderSlivers: true,
                physics: const AlwaysScrollableScrollPhysics(),
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    SliverOverlapAbsorber(
                      handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                        context,
                      ),
                      sliver: _buildFeedAppBar(theme, viewModel),
                    ),
                  ];
                },
                body: Builder(
                  builder: (context) {
                    return NotificationListener<ScrollNotification>(
                      onNotification: (notification) =>
                          _handleFeedScrollNotification(
                        notification,
                        viewModel,
                      ),
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: _buildFeedBodySlivers(
                          context,
                          theme,
                          viewModel,
                          showInitialLoading: showInitialLoading,
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final viewModel = context.read<CommunityFeedViewModel>();
          final result =
              await AppRouter.push(context, const CreatePostScreen());
          if (result is Map<String, dynamic>) {
            final optimisticPost = result['optimisticPost'] as Post;
            final title = result['title'] as String?;
            final content = result['content'] as String;
            final topic = result['topic'] as PostTopicModel?;
            final mediaUploads =
                result['mediaUploads'] as List<PostMediaUpload>;
            final locationId = result['locationId'] as int?;

            viewModel.uploadPostInBackground(
              optimisticPost: optimisticPost,
              title: title,
              content: content,
              topic: topic,
              mediaUploads: mediaUploads,
              locationId: locationId,
            );
          }
        },
        shape: CircleBorder(),
        backgroundColor: theme.primary,
        child: Icon(
          Icons.add,
          color: theme.white,
          size: 32.d,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  SliverAppBar _buildFeedAppBar(
    BaseTheme theme,
    CommunityFeedViewModel viewModel,
  ) {
    final feedHeaderHeight = 100.h;

    return SliverAppBar(
      automaticallyImplyLeading: false,
      primary: false,
      pinned: false,
      floating: true,
      snap: false,
      toolbarHeight: feedHeaderHeight,
      collapsedHeight: feedHeaderHeight,
      elevation: 0,
      backgroundColor: theme.surface,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 0,
      flexibleSpace: _buildFeedHeader(theme, viewModel),
    );
  }

  Widget _buildFeedHeader(BaseTheme theme, CommunityFeedViewModel viewModel) {
    final locationLabel =
        viewModel.locationLabel ?? ViewConstants.worldwide.tr();
    final selectedName = viewModel.selectedTopic?.name;

    return Container(
      color: theme.surface,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFeedTitleRow(theme),
            CommunityFeedFilterTile(
              theme: theme,
              isTopicsLoading:
                  viewModel.isTopicsLoading && viewModel.topics.isEmpty,
              topicLabel: selectedName ?? ViewConstants.allPosts.tr(),
              topicMuted: false,
              onTopicTap: () async {
                final result = await AppRouter.push<SelectTopicResult?>(
                  context,
                  SelectTopicScreen(allowPickAll: true),
                );
                if (!mounted) return;
                if (result is SelectTopicResultAll) {
                  viewModel.loadPosts(topic: null, refresh: true);
                } else if (result is SelectTopicResultTopic) {
                  viewModel.loadPosts(topic: result.topic, refresh: true);
                }
              },
              locationLabel: locationLabel,
              onLocationTap: () {
                showModalSheet(
                  context: context,
                  content: LocationTypeSelectionSheet(
                    communityFeedViewModel: viewModel,
                  ),
                  backgroundColor: Colors.transparent,
                  isScrollControlled: true,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedTitleRow(BaseTheme theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Gap(AppConstants.gap16Px.w),
        Expanded(
          child: TranslatedText(
            ViewConstants.appTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.title,
          ),
        ),
        Selector<ConversationsViewModel, bool>(
          selector: (_, viewModel) => viewModel.hasUnreadMessages,
          builder: (context, hasUnreadMessages, child) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  onPressed: () {
                    AppRouter.push(
                      context,
                      const ChatsListingScreen(),
                    );
                  },
                  icon: Icon(
                    Icons.chat_bubble_outline,
                    color: theme.primaryText,
                    size: 24.d,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(),
                ),
                if (hasUnreadMessages)
                  Positioned(
                    right: 9.w,
                    top: 12.h,
                    child: IgnorePointer(
                      child: Container(
                        width: 10.d,
                        height: 10.d,
                        decoration: BoxDecoration(
                          color: theme.critical,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusMax,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        AnimatedBuilder(
          animation: _notificationBadgeViewModel,
          builder: (context, child) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  onPressed: () {
                    // Open notifications immediately; any badge resync happens
                    // only after the route closes.
                    final navigation = AppRouter.push(
                      context,
                      const NotificationsScreen(),
                    );
                    navigation.then((_) {
                      _notificationBadgeViewModel.fetchUnreadBadgeCount();
                    });
                  },
                  icon: Icon(
                    Icons.notifications_outlined,
                    color: theme.primaryText,
                    size: 24.d,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(),
                ),
                if (_notificationBadgeViewModel.hasUnreadBadge)
                  Positioned(
                    right: 6.w,
                    top: 8.h,
                    child: IgnorePointer(
                      child: Container(
                        constraints: BoxConstraints(
                          minWidth: 16.w,
                          minHeight: 16.h,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: AppConstants.gap4Px.w,
                          vertical: AppConstants.gap2Px.h,
                        ),
                        decoration: BoxDecoration(
                          color: theme.critical,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusMax,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _notificationBadgeViewModel.unreadBadgeLabel,
                          style: TextStyle(
                            color: theme.white,
                            fontSize: AppConstants.font10Px.f,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        IconButton(
          onPressed: () {
            AppRouter.push(context, const SettingsScreen());
          },
          icon: ProfileAvatar(
            url: context.watch<AuthViewModel>().appUser?.photoUrl,
            size: 28.d,
          ),
          padding: EdgeInsets.zero,
          constraints: BoxConstraints(),
        ),
        Gap(AppConstants.gap8Px.w),
      ],
    );
  }

  List<Widget> _buildFeedBodySlivers(
    BuildContext context,
    BaseTheme theme,
    CommunityFeedViewModel viewModel, {
    required bool showInitialLoading,
  }) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final slivers = <Widget>[
      SliverOverlapInjector(
        handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
      ),
    ];

    if (showInitialLoading) {
      slivers.add(
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => SkeletonPostCard(showDivider: index < 1),
            childCount: 2,
          ),
        ),
      );
      slivers.add(SliverToBoxAdapter(child: SizedBox(height: bottomPadding)));
      return slivers;
    }

    if (viewModel.posts.isEmpty && !viewModel.isLoading) {
      slivers.add(
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: TranslatedText(
              ViewConstants.noPosts,
              style: theme.themeData.textTheme.bodyMedium?.copyWith(
                color: theme.subText,
              ),
            ),
          ),
        ),
      );
      return slivers;
    }

    final posts = viewModel.posts;
    slivers.add(
      SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            if (index >= posts.length) {
              return Container(
                height: 44.h,
                alignment: Alignment.center,
                child: SizedBox(
                  height: 24.d,
                  width: 24.d,
                  child: CircularProgressIndicator(
                    color: theme.primary,
                  ),
                ),
              );
            }

            final post = posts[index];

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PostCard(
                  post: post,
                  viewModel: viewModel,
                ),
                if (index < posts.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: theme.dividerColor,
                  ),
              ],
            );
          },
          childCount: posts.length + (viewModel.isLoadingMore ? 1 : 0),
        ),
      ),
    );
    slivers.add(SliverToBoxAdapter(child: SizedBox(height: bottomPadding)));
    return slivers;
  }

  bool _handleFeedScrollNotification(
    ScrollNotification notification,
    CommunityFeedViewModel viewModel,
  ) {
    if (notification.metrics.axis != Axis.vertical ||
        notification.metrics.maxScrollExtent <= 0 ||
        viewModel.posts.isEmpty) {
      return false;
    }

    if (notification.metrics.extentAfter <= 600.h) {
      viewModel.loadMoreIfNeeded(viewModel.posts.length - 10);
    }

    return false;
  }
}
