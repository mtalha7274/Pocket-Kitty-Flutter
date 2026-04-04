import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:pet_assistant/views/terms_permission_screen.dart';
import '../../config/theme/fonts.dart';
import '../../core/utils/enums.dart';
import '../../models/post_topic_model.dart';
import '../../models/post_models.dart';
import '../../widgets/custom_refresh_indicator.dart';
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
  final ScrollController _scrollController = ScrollController();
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
    _scrollController.addListener(_onScroll);
    _authViewModel.addListener(_onAuthStateChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndLoadPosts();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _feedVideoController.pauseAll();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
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

    final viewModel = context.read<CommunityFeedViewModel>();
    final locationType = viewModel.locationType;
    final needsUserLocation = locationType == LocationType.city ||
        locationType == LocationType.country;
    _hasRefreshedWithAuthContext = true;

    if (!needsUserLocation) return;

    viewModel.loadPosts(
      topic: viewModel.selectedTopic,
      refresh: true,
    );
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      final viewModel = context.read<CommunityFeedViewModel>();
      final posts = viewModel.posts;
      if (posts.isNotEmpty) {
        viewModel.loadMoreIfNeeded(posts.length - 10);
      }
    }
  }

  Future<void> _onRefresh(CommunityFeedViewModel viewModel) async {
    await viewModel.loadNewPosts(topic: viewModel.selectedTopic);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              color: theme.surface,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Gap(AppConstants.gap16Px.w),
                      TranslatedText(
                        ViewConstants.appTitle,
                        style: AppFonts.title,
                      ),
                      const Spacer(),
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
                                  // Open notifications immediately; any badge
                                  // resync happens only after the route closes.
                                  final navigation = AppRouter.push(
                                    context,
                                    const NotificationsScreen(),
                                  );
                                  navigation.then((_) {
                                    _notificationBadgeViewModel
                                        .fetchUnreadBadgeCount();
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
                                    // Keep the unread badge visually on top
                                    // without blocking taps on the icon below.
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
                                        _notificationBadgeViewModel
                                            .unreadBadgeLabel,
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
                      GestureDetector(
                          onTap: () {
                            AppRouter.push(context, TermsPermissionScreen());
                          },
                          child: Icon(
                            Icons.privacy_tip_outlined,
                            color: theme.primaryText,
                            size: 24.d,
                          )),
                      Gap(20.w),
                    ],
                  ),
                  Consumer<CommunityFeedViewModel>(
                    builder: (context, feedVm, child) {
                      final authVm = context.watch<AuthViewModel>();
                      final locationLabel = authVm.formattedLocation(
                            feedVm.locationType,
                          ) ??
                          ViewConstants.worldwide.tr();
                      final selectedName = feedVm.selectedTopic?.name;
                      return CommunityFeedFilterTile(
                        theme: theme,
                        isTopicsLoading:
                            feedVm.isTopicsLoading && feedVm.topics.isEmpty,
                        topicLabel: selectedName ?? ViewConstants.allPosts.tr(),
                        topicMuted: false,
                        onTopicTap: () async {
                          final result =
                              await AppRouter.push<SelectTopicResult?>(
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
                ],
              ),
            ),
          ),
          Expanded(
            child: Consumer<CommunityFeedViewModel>(
              builder: (context, viewModel, child) {
                final authViewModel = context.watch<AuthViewModel>();
                final isAuthLoading =
                    authViewModel.authLoadingState == LoadingState.fetching;

                if (_isInitialLoad ||
                    (isAuthLoading && viewModel.posts.isEmpty) ||
                    (viewModel.isLoading && viewModel.posts.isEmpty)) {
                  return CustomRefreshIndicator(
                    onRefresh: () => _onRefresh(viewModel),
                    child: ListView.builder(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom,
                      ),
                      itemCount: 2,
                      itemBuilder: (context, index) => SkeletonPostCard(
                        showDivider: index < 1,
                      ),
                    ),
                  );
                }

                if (viewModel.posts.isEmpty && !viewModel.isLoading) {
                  return CustomRefreshIndicator(
                    onRefresh: () => _onRefresh(viewModel),
                    child: Center(
                      child: TranslatedText(
                        ViewConstants.noPosts,
                        style: theme.themeData.textTheme.bodyMedium?.copyWith(
                          color: theme.subText,
                        ),
                      ),
                    ),
                  );
                }

                return _buildFeed(theme, viewModel);
              },
            ),
          ),
        ],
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

  Widget _buildFeed(BaseTheme theme, CommunityFeedViewModel viewModel) {
    final posts = viewModel.posts;

    return RefreshIndicator(
      onRefresh: () => _onRefresh(viewModel),
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        itemCount: posts.length + (viewModel.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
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

          return PostCard(
            post: post,
            viewModel: viewModel,
          );
        },
        separatorBuilder: (context, index) {
          if (index >= posts.length) return SizedBox.shrink();
          return Divider(
            height: 1,
            thickness: 1,
            color: theme.dividerColor,
          );
        },
      ),
    );
  }
}
