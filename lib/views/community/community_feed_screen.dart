import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/custom_refresh_indicator.dart';
import 'create_post_screen.dart';
import 'package:pet_assistant/config/theme/fonts.dart';
import 'package:pet_assistant/core/utils/responsive.dart';
import 'package:provider/provider.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/community_view_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/utils/time_utils.dart';
import '../../core/utils/ui.dart';
import '../../models/post_models.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/community_view_widgets.dart';
import '../../widgets/translated_text.dart';
import '../../widgets/popups/native_popup.dart';
import '../../viewmodels/auth_view_model.dart';
import 'comments_screen.dart';

class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  final ScrollController _scrollController = ScrollController();
  int _selectedFilterIndex = 0;
  bool _hasLoadedInitialPosts = false;
  final List<String> _filters = [
    CommunityViewConstants.allPosts,
    CommunityViewConstants.funnyMoments,
    CommunityViewConstants.lostAndFound,
    CommunityViewConstants.memorial,
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    final authViewModel = context.read<AuthViewModel>();
    authViewModel.addListener(_onAuthStateChanged);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    final authViewModel = context.read<AuthViewModel>();
    authViewModel.removeListener(_onAuthStateChanged);
    super.dispose();
  }

  void _onAuthStateChanged() {
    if (!_hasLoadedInitialPosts) {
      _checkAndLoadPosts();
    }
  }

  void _checkAndLoadPosts() {
    final authViewModel = context.read<AuthViewModel>();
    if (authViewModel.authLoadingState == AuthLoadingState.fetched &&
        !_hasLoadedInitialPosts &&
        mounted) {
      _hasLoadedInitialPosts = true;
      final viewModel = context.read<CommunityFeedViewModel>();
      viewModel.loadPosts(refresh: true);
    }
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

  PostTopic? _getTopicFromFilter(int index) {
    switch (index) {
      case 0:
        return null;
      case 1:
        return PostTopic.funnyMoment;
      case 2:
        return PostTopic.lostAndFound;
      case 3:
        return PostTopic.memorial;
      default:
        return null;
    }
  }

  Color _getTopicColor(PostTopic topic) {
    switch (topic) {
      case PostTopic.funnyMoment:
        return Colors.teal;
      case PostTopic.lostAndFound:
        return Colors.red;
      case PostTopic.memorial:
        return Colors.purple;
    }
  }

  String _getTopicTranslationKey(PostTopic topic) {
    switch (topic) {
      case PostTopic.funnyMoment:
        return CommunityViewConstants.funnyMoment;
      case PostTopic.lostAndFound:
        return CommunityViewConstants.lostAndFound;
      case PostTopic.memorial:
        return CommunityViewConstants.memorial;
    }
  }

  Future<void> _onRefresh(CommunityFeedViewModel viewModel) async {
    final topic = _getTopicFromFilter(_selectedFilterIndex);
    await viewModel.loadPosts(topic: topic, refresh: false);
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
              child: CommunityFilterChips(
                items: _filters,
                selectedIndex: _selectedFilterIndex,
                onSelected: (index) {
                  setState(() => _selectedFilterIndex = index);
                  final viewModel = context.read<CommunityFeedViewModel>();
                  viewModel.loadPosts(
                    topic: _getTopicFromFilter(index),
                    refresh: true,
                  );
                },
                height: 56.h,
              ),
            ),
          ),
          Expanded(
            child: Consumer<CommunityFeedViewModel>(
              builder: (context, viewModel, child) {
                if (viewModel.isLoading && viewModel.posts.isEmpty) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: theme.primary,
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
        onPressed: () {
          AppRouter.push(context, const CreatePostScreen());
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

    return CustomRefreshIndicator(
      onRefresh: () => _onRefresh(viewModel),
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: posts.length + (viewModel.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= posts.length) {
            return Container(
              height: 56.h,
              alignment: Alignment.center,
              child: CircularProgressIndicator(
                color: theme.primary,
              ),
            );
          }

          final post = posts[index];
          final authorName = post.authorName ?? ViewConstants.unknown.tr();
          final authorPhotoUrl = post.authorPhotoUrl;

          return _buildPostCard(
              context, theme, post, authorName, authorPhotoUrl, viewModel);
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

  Widget _buildPostCard(
    BuildContext context,
    BaseTheme theme,
    Post post,
    String authorName,
    String? authorPhotoUrl,
    CommunityFeedViewModel viewModel,
  ) {
    final initials = authorName
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0].toUpperCase() : '')
        .take(2)
        .join();

    final timeAgo = post.createdAt != null
        ? formatTimeAgo(post.createdAt!)
        : ViewConstants.unknownTime.tr();

    final topicColor = _getTopicColor(post.topic);
    final topicKey = _getTopicTranslationKey(post.topic);

    final firstImageUrl =
        post.mediaUrls?.isNotEmpty == true ? post.mediaUrls!.first : null;

    return Container(
      color: theme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppConstants.gap16Px.w,
              vertical: AppConstants.gap16Px.h,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    if (authorPhotoUrl != null)
                      ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: authorPhotoUrl,
                          width: 40.w,
                          height: 40.h,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            width: 40.w,
                            height: 40.h,
                            color: theme.dividerColor,
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: theme.primary,
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            width: 40.w,
                            height: 40.h,
                            decoration: BoxDecoration(
                              color: theme.dividerColor,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                initials,
                                style: TextStyle(
                                  color: theme.primaryText,
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppConstants.font14Px.f,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 40.w,
                        height: 40.h,
                        decoration: BoxDecoration(
                          color: theme.dividerColor,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            initials,
                            style: TextStyle(
                              color: theme.primaryText,
                              fontWeight: FontWeight.bold,
                              fontSize: AppConstants.font14Px.f,
                            ),
                          ),
                        ),
                      ),
                    SizedBox(width: AppConstants.gap12Px.w),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authorName,
                          style: theme.themeData.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.primaryText,
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              "$timeAgo • ",
                              style:
                                  theme.themeData.textTheme.bodySmall?.copyWith(
                                color: theme.subText,
                                fontSize: AppConstants.font12Px.f,
                              ),
                            ),
                            TranslatedText(
                              topicKey,
                              style:
                                  theme.themeData.textTheme.bodySmall?.copyWith(
                                color: topicColor,
                                fontWeight: FontWeight.bold,
                                fontSize: AppConstants.font12Px.f,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                if (_isOwnPost(post, context)) _buildMoreMenu(theme, post),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
            child: Text(
              post.content,
              style: AppFonts.text,
            ),
          ),
          if (firstImageUrl != null) ...[
            SizedBox(height: AppConstants.gap12Px.h),
            Container(
              constraints: BoxConstraints(
                maxHeight: Responsive.designScreenHeight.h,
                maxWidth: Responsive.designScreenWidth.w,
              ),
              color: theme.surface,
              child: CachedNetworkImage(
                imageUrl: firstImageUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  height: 200.h,
                  color: theme.dividerColor,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: theme.primary,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  height: 200.h,
                  color: theme.dividerColor,
                  child: Center(
                    child: Icon(Icons.broken_image, color: theme.subText),
                  ),
                ),
              ),
            ),
          ],
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppConstants.gap16Px.w,
              vertical: AppConstants.gap16Px.h,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _buildLikeButton(theme, post, viewModel),
                    _buildCommentButton(theme, post.id, post.commentsCount),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isOwnPost(Post post, BuildContext context) {
    final authViewModel = context.read<AuthViewModel>();
    final currentUser = authViewModel.appUser;
    return currentUser?.id != null && post.authorId == currentUser!.id;
  }

  Widget _buildMoreMenu(BaseTheme theme, Post post) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_horiz, color: theme.subText),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radius10Px),
      ),
      color: theme.surface,
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'delete',
          child: TranslatedText(
            ViewConstants.delete,
            style: TextStyle(
              color: theme.primaryText,
              fontSize: AppConstants.font14Px.f,
            ),
          ),
        ),
      ],
      onSelected: (value) {
        if (value == 'delete') {
          _showDeleteDialog(post);
        }
      },
    );
  }

  void _showDeleteDialog(Post post) {
    showNativePopup(
      context,
      title: ViewConstants.deletePost,
      description: ViewConstants.deletePostDescription,
      secondaryActionTitle: ViewConstants.cancel,
      primaryActionTitle: ViewConstants.delete,
      secondaryAction: () {},
      primaryAction: () async {
        if (post.id != null) {
          final viewModel = context.read<CommunityFeedViewModel>();
          final success = await viewModel.deletePost(post.id!);
          if (success && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: TranslatedText(ViewConstants.delete),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      },
    );
  }

  Widget _buildLikeButton(
      BaseTheme theme, Post post, CommunityFeedViewModel viewModel) {
    final isLiked = post.isLikedByMe;
    final likesCount = post.likesCount;

    return GestureDetector(
      onTap: () {
        if (post.id != null) {
          viewModel.toggleLike(post.id!);
        }
      },
      behavior: HitTestBehavior.opaque,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: 60.w),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) {
                return ScaleTransition(
                  scale: animation,
                  child: child,
                );
              },
              child: ColorFiltered(
                key: ValueKey<bool>(isLiked),
                colorFilter: ColorFilter.mode(
                  isLiked ? theme.primary : theme.subText,
                  BlendMode.srcIn,
                ),
                child: Image.asset(
                  isLiked ? AppAssets.pawFilled : AppAssets.pawOutlined,
                  width: AppConstants.gap24Px.w,
                  height: AppConstants.gap24Px.h,
                ),
              ),
            ),
            SizedBox(width: AppConstants.gap8Px.w),
            Text(
              likesCount.toString(),
              style: TextStyle(
                color: theme.subText,
                fontWeight: FontWeight.bold,
                fontSize: AppConstants.font12Px.f,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentButton(BaseTheme theme, int? postId, int commentsCount) {
    return GestureDetector(
      onTap: () {
        if (postId != null) {
          showModalSheet(
            context: context,
            isScrollControlled: true,
            content: CommentsScreen(postId: postId),
          );
        }
      },
      behavior: HitTestBehavior.opaque,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: 60.w),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ColorFiltered(
              colorFilter: ColorFilter.mode(
                theme.subText,
                BlendMode.srcIn,
              ),
              child: Image.asset(
                AppAssets.comment,
                width: AppConstants.gap24Px.w,
                height: AppConstants.gap24Px.h,
              ),
            ),
            SizedBox(width: AppConstants.gap8Px.w),
            Text(
              commentsCount.toString(),
              style: TextStyle(
                color: theme.subText,
                fontWeight: FontWeight.bold,
                fontSize: AppConstants.font12Px.f,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
