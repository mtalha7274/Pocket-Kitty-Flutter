import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../config/theme/fonts.dart';
import '../../core/utils/enums.dart';
import '../../models/post_topic_model.dart';
import '../../models/post_models.dart';
import '../chat/chats_listing_screen.dart';
import '../notifications_screen.dart';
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
    await viewModel.ensureTopicsLoaded();
    await viewModel.loadPosts(refresh: true);
    if (!mounted) {
      return;
    }
    _isLoadingInitialPosts = false;
    setState(() {
      _isInitialLoad = false;
      _hasLoadedInitialPosts = true;
    });
    _refreshWithAuthContextIfNeeded(
      _authViewModel.authLoadingState == LoadingState.fetched,
    );
  }

  void _refreshWithAuthContextIfNeeded(bool isAuthReady) {
    if (!isAuthReady ||
        !_didInitialLoadBeforeAuthReady ||
        _hasRefreshedWithAuthContext) {
      return;
    }
    _hasRefreshedWithAuthContext = true;
  }

  bool _handleFeedScrollNotification(
    ScrollNotification notification,
    CommunityFeedViewModel viewModel,
  ) {
    if (notification.metrics.axis != Axis.vertical) {
      return false;
    }

    if (notification.metrics.extentAfter < 600.h) {
      final posts = viewModel.posts;
      if (posts.isNotEmpty) {
        viewModel.loadMoreIfNeeded(posts.length - 10);
      }
    }

    return false;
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

            return RefreshIndicator(
              notificationPredicate: (notification) =>
                  notification.metrics.axis == Axis.vertical,
              onRefresh: () => _onRefresh(viewModel),
              child: NestedScrollView(
                floatHeaderSlivers: true,
                physics: const AlwaysScrollableScrollPhysics(),
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    _buildAppBarSliver(theme),
                    _buildFilterHeaderSliver(theme),
                  ];
                },
                body: NotificationListener<ScrollNotification>(
                  onNotification: (notification) =>
                      _handleFeedScrollNotification(notification, viewModel),
                  child: _buildFeedBody(theme, viewModel, authViewModel),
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

  Widget _buildAppBarSliver(BaseTheme theme) {
    return SliverAppBar(
      automaticallyImplyLeading: false,
      backgroundColor: theme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      pinned: false,
      floating: true,
      snap: false,
      primary: false,
      toolbarHeight: 52.h,
      titleSpacing: 0,
      title: _buildAppBarContent(theme),
    );
  }

  Widget _buildAppBarContent(BaseTheme theme) {
    return SizedBox(
      height: 52.h,
      child: Row(
        children: [
          Gap(AppConstants.gap16Px.w),
          Expanded(
            child: TranslatedText(
              ViewConstants.appTitle,
              style: AppFonts.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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
                    constraints: const BoxConstraints(),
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
                    constraints: const BoxConstraints(),
                  ),
                  if (_notificationBadgeViewModel.hasUnreadBadge)
                    Positioned(
                      right: 6.w,
                      top: 8.h,
                      child: IgnorePointer(
                        // Keep the unread badge visually on top without
                        // blocking taps on the icon below.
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
          Gap(AppConstants.gap8Px.w),
        ],
      ),
    );
  }

  Widget _buildFilterHeaderSliver(BaseTheme theme) {
    return SliverPersistentHeader(
      floating: true,
      delegate: _CommunityFeedFilterHeaderDelegate(
        height: 48.h,
        theme: theme,
        child: Consumer<CommunityFeedViewModel>(
          builder: (context, feedVm, child) {
            final locationLabel =
                feedVm.locationLabel ?? ViewConstants.worldwide.tr();
            final selectedName = feedVm.selectedTopic?.name;
            return CommunityFeedFilterTile(
              theme: theme,
              isTopicsLoading: feedVm.isTopicsLoading && feedVm.topics.isEmpty,
              topicLabel: selectedName ?? ViewConstants.allPosts.tr(),
              topicMuted: false,
              onTopicTap: () async {
                final result = await AppRouter.push<SelectTopicResult?>(
                  context,
                  SelectTopicScreen(allowPickAll: true),
                );
                if (!context.mounted) return;
                final vm = context.read<CommunityFeedViewModel>();
                if (result is SelectTopicResultAll) {
                  vm.loadPosts(topic: null, refresh: true);
                } else if (result is SelectTopicResultTopic) {
                  vm.loadPosts(topic: result.topic, refresh: true);
                }
              },
              locationLabel: locationLabel,
              onLocationTap: () {
                showModalSheet(
                  context: context,
                  content: LocationTypeSelectionSheet(
                    communityFeedViewModel: feedVm,
                  ),
                  backgroundColor: Colors.transparent,
                  isScrollControlled: true,
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildFeedBody(
    BaseTheme theme,
    CommunityFeedViewModel viewModel,
    AuthViewModel authViewModel,
  ) {
    final isAuthLoading =
        authViewModel.authLoadingState == LoadingState.fetching;

    if (_isInitialLoad ||
        (isAuthLoading && viewModel.posts.isEmpty) ||
        (viewModel.isLoading && viewModel.posts.isEmpty)) {
      return CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => SkeletonPostCard(
                showDivider: index < 1,
              ),
              childCount: 2,
            ),
          ),
          _buildBottomPaddingSliver(),
        ],
      );
    }

    if (viewModel.posts.isEmpty && !viewModel.isLoading) {
      return CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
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
        ],
      );
    }

    return _buildFeed(theme, viewModel);
  }

  Widget _buildFeed(BaseTheme theme, CommunityFeedViewModel viewModel) {
    final posts = viewModel.posts;
    final childCount = posts.isEmpty
        ? (viewModel.isLoadingMore ? 1 : 0)
        : posts.length * 2 - 1 + (viewModel.isLoadingMore ? 2 : 0);

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              if (index.isEven) {
                final postIndex = index ~/ 2;
                if (postIndex < posts.length) {
                  return PostCard(
                    post: posts[postIndex],
                    viewModel: viewModel,
                  );
                }
              }

              if (index.isOdd) {
                return Divider(
                  height: 1,
                  thickness: 1,
                  color: theme.dividerColor,
                );
              }

              return _buildLoadingMoreIndicator(theme);
            },
            childCount: childCount,
          ),
        ),
        _buildBottomPaddingSliver(),
      ],
    );
  }

  Widget _buildLoadingMoreIndicator(BaseTheme theme) {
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

  Widget _buildBottomPaddingSliver() {
    return SliverToBoxAdapter(
      child: SizedBox(
        height: MediaQuery.paddingOf(context).bottom,
      ),
    );
  }
}

class _CommunityFeedFilterHeaderDelegate
    extends SliverPersistentHeaderDelegate {
  const _CommunityFeedFilterHeaderDelegate({
    required this.height,
    required this.theme,
    required this.child,
  });

  final double height;
  final BaseTheme theme;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      color: theme.surface,
      child: SizedBox.expand(
        child: child,
      ),
    );
  }

  @override
  bool shouldRebuild(_CommunityFeedFilterHeaderDelegate oldDelegate) {
    return height != oldDelegate.height ||
        theme != oldDelegate.theme ||
        child != oldDelegate.child;
  }
}
