import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/utils/community_storage_paths.dart';
import '../../core/utils/community_video_controller_cache.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/utils/enums.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../data/repositories/remote/posts/user_repository.dart';
import '../../data/repositories/remote/storage/storage_repository.dart';
import '../../injection_container.dart';
import '../../models/post_models.dart';
import '../../models/storage_upload_models.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/post_detail_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/community_feed_widgets/comment_card.dart';
import '../../widgets/community_feed_widgets/post_card.dart';
import '../../widgets/community_feed_widgets/skeleton_comment_card.dart';
import '../../widgets/community_feed_widgets/skeleton_post_card.dart';
import '../../widgets/action_input_tile.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/translated_text.dart';
import '../feed/video_viewer_screen.dart';
import '../mixins/image_editor.dart';
import '../mixins/image_picker.dart';
import '../sheets/comment_options_sheet.dart';

class PostDetailScreen extends StatefulWidget {
  final int postId;
  final NotificationType notificationType;
  final int? targetCommentId;
  final int? parentCommentId;
  final Post? initialPost;
  final VoidCallback? onOpened;

  const PostDetailScreen({
    super.key,
    required this.postId,
    required this.notificationType,
    this.targetCommentId,
    this.parentCommentId,
    this.initialPost,
    this.onOpened,
  });

  @override
  State<PostDetailScreen> createState() => _NotificationDetailScreenState();
}

class _NotificationDetailScreenState extends State<PostDetailScreen>
    with ImagePickerMixin, ImageEditorMixin {
  late final PostDetailViewModel _viewModel;
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  bool _hasText = false;
  XFile? _selectedImage;
  bool _isCompressing = false;
  double _compressionProgress = 0.0;
  String? _compressedImagePath;
  PreparedStorageUploadSlot? _preparedCommentImageUploadSlot;
  int? _replyingToCommentId;
  String? _replyingToAuthorName;
  final Map<int, VideoPlayerController> _videoControllers = {};
  final Map<int, PostMedia> _videoControllerPaths = {};
  final Map<int, Future<VideoPlayerController>> _videoControllerLoadFutures =
      {};
  String? _videoControllersSignature;
  bool _isInitializingVideoControllers = false;
  int? _autoplayVideoIndex;
  bool _isAutoplayVideoMuted = true;

  @override
  void initState() {
    super.initState();
    final authViewModel = context.read<AuthViewModel>();
    final feedViewModel = context.read<CommunityFeedViewModel>();
    final initialPost =
        widget.initialPost ?? feedViewModel.getPostById(widget.postId);
    _viewModel = PostDetailViewModel(
      postRepository: sl<PostRepository>(),
      authViewModel: authViewModel,
      storageRepository: sl<StorageRepository>(),
      locationRepoLocal: sl(),
      topicsLocalRepo: sl(),
      topicsRemoteRepo: sl(),
      userRepository: sl<UserRepository>(),
      postId: widget.postId,
      notificationType: widget.notificationType,
      targetCommentId: widget.targetCommentId,
      parentCommentId: widget.parentCommentId,
      initialPost: initialPost,
      feedViewModel: feedViewModel,
    );

    _commentController.addListener(_onTextChanged);
    _scrollController.addListener(_onScroll);
    if (initialPost != null) {
      _primeReadyVideoControllers(initialPost);
      _ensureVideoControllers(initialPost);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onOpened?.call();
      _viewModel.loadInitialData();
    });
  }

  @override
  void dispose() {
    _disposeVideoControllers();
    _commentController.dispose();
    _commentFocusNode.dispose();
    _scrollController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  bool get _canPost => _hasText || _selectedImage != null;

  void _onTextChanged() {
    setState(() {
      _hasText = _commentController.text.trim().isNotEmpty;
    });
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent * 0.9) {
      final comments = _viewModel.commentsViewModel.comments;
      if (comments.isNotEmpty) {
        _viewModel.commentsViewModel.loadMoreIfNeeded(comments.length - 15);
      }
    }
  }

  void _startReply(int commentId, String authorName) {
    setState(() {
      _replyingToCommentId = commentId;
      _replyingToAuthorName = authorName;
    });
    _commentFocusNode.requestFocus();
  }

  void _cancelReply() {
    setState(() {
      _replyingToCommentId = null;
      _replyingToAuthorName = null;
    });
  }

  bool _isOwnComment(int commentAuthorId) {
    final authViewModel = context.read<AuthViewModel>();
    final currentUser = authViewModel.appUser;
    return currentUser?.id != null && commentAuthorId == currentUser!.id;
  }

  void _showCommentOptions(
    BuildContext context,
    int commentId, {
    int? parentId,
    bool clearHighlightedOnDelete = false,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentOptionsSheet(
        onDelete: () async {
          final didDelete = await _viewModel.commentsViewModel.deleteComment(
            commentId,
            parentId: parentId,
          );
          if (clearHighlightedOnDelete && didDelete) {
            _viewModel.clearHighlightedComment(commentId);
          }
        },
      ),
    );
  }

  void _ensureVideoControllers(Post post) {
    final signature = _buildVideoControllersSignature(post);
    if (_videoControllersSignature == signature ||
        _isInitializingVideoControllers) {
      return;
    }

    _initializeVideoControllers(post, signature);
  }

  String _buildVideoControllersSignature(Post post) {
    final mediaItems = post.mediaUrls ?? const <PostMedia>[];
    return mediaItems
        .map(
          (media) =>
              '${media.type}:${media.storage ?? ''}:${media.url}:${media.thumbnailUrl ?? ''}',
        )
        .join('|');
  }

  void _primeReadyVideoControllers(Post post) {
    final mediaItems = post.mediaUrls ?? const <PostMedia>[];
    final readyControllers =
        CommunityVideoControllerCache.instance.retainReadyPostControllers(
      bucket: AppConstants.communityStorageBucket,
      mediaItems: mediaItems,
    );

    if (readyControllers.isEmpty) {
      return;
    }

    CommunityVideoControllerCache.instance.releaseAll(
      bucket: AppConstants.communityStorageBucket,
      mediaItems: _videoControllerPaths.values,
    );

    _videoControllers
      ..clear()
      ..addAll(readyControllers);
    _videoControllerPaths
      ..clear()
      ..addEntries(
        readyControllers.keys.map(
          (index) => MapEntry(index, mediaItems[index]),
        ),
      );
    _autoplayVideoIndex =
        CommunityVideoControllerCache.instance.firstVideoEntry(mediaItems)?.key;

    unawaited(_configureVideoControllers(
      controllers: readyControllers,
      firstVideoIndex: _autoplayVideoIndex,
    ));
  }

  Future<void> _configureVideoControllers({
    required Map<int, VideoPlayerController> controllers,
    required int? firstVideoIndex,
  }) async {
    for (final entry in controllers.entries) {
      await entry.value.pause();
      await entry.value.setLooping(entry.key == firstVideoIndex);
      await entry.value.setVolume(
        entry.key == firstVideoIndex ? (_isAutoplayVideoMuted ? 0 : 1) : 1,
      );
    }

    await _playAutoplayVideoIfReady(firstVideoIndex);
  }

  Future<void> _playAutoplayVideoIfReady(int? autoplayIndex) async {
    if (autoplayIndex == null) return;

    final controller = _videoControllers[autoplayIndex];
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    await controller.play();
  }

  Future<VideoPlayerController> _ensureVideoController({
    required int index,
    required PostMedia mediaItem,
    required int? firstVideoIndex,
  }) {
    final pendingController = _videoControllerLoadFutures[index];
    if (pendingController != null) {
      return pendingController;
    }

    final existingController = _videoControllers[index];
    if (existingController != null) {
      return Future.value(existingController);
    }

    final future = CommunityVideoControllerCache.instance
        .acquireConfigured(
      bucket: AppConstants.communityStorageBucket,
      mediaItem: mediaItem,
      looping: index == firstVideoIndex,
      volume: index == firstVideoIndex ? (_isAutoplayVideoMuted ? 0 : 1) : 1,
    )
        .then((controller) {
      if (!mounted) {
        return controller;
      }

      if (_videoControllers[index] != controller ||
          _videoControllerPaths[index]?.url != mediaItem.url ||
          _videoControllerPaths[index]?.storage != mediaItem.storage) {
        setState(() {
          _videoControllers[index] = controller;
          _videoControllerPaths[index] = mediaItem;
        });
      }

      return controller;
    }).catchError((error) {
      if (mounted &&
          (_videoControllers[index] != null ||
              _videoControllerPaths[index]?.url == mediaItem.url)) {
        setState(() {
          _videoControllers.remove(index);
          _videoControllerPaths.remove(index);
        });
      }
      throw error;
    }).whenComplete(() {
      _videoControllerLoadFutures.remove(index);
    });

    _videoControllerLoadFutures[index] = future;
    _videoControllerPaths[index] = mediaItem;

    return future;
  }

  Future<void> _initializeVideoControllers(Post post, String signature) async {
    _isInitializingVideoControllers = true;
    final mediaItems = post.mediaUrls ?? const <PostMedia>[];
    final videoEntries =
        CommunityVideoControllerCache.instance.videoEntries(mediaItems);
    final firstVideoIndex =
        CommunityVideoControllerCache.instance.firstVideoEntry(mediaItems)?.key;

    final expectedVideoIndexes = videoEntries.map((entry) => entry.key).toSet();
    final hasMismatchedControllers = _videoControllerPaths.entries.any(
      (entry) =>
          !expectedVideoIndexes.contains(entry.key) ||
          mediaItems[entry.key].url != entry.value.url ||
          mediaItems[entry.key].storage != entry.value.storage,
    );
    if (hasMismatchedControllers) {
      _disposeVideoControllers();
    }

    _autoplayVideoIndex = firstVideoIndex;

    final firstVideoFuture = firstVideoIndex == null
        ? null
        : _ensureVideoController(
            index: firstVideoIndex,
            mediaItem: mediaItems[firstVideoIndex],
            firstVideoIndex: firstVideoIndex,
          );

    if (firstVideoFuture != null) {
      unawaited(
        firstVideoFuture
            .then((_) => _playAutoplayVideoIfReady(firstVideoIndex))
            .catchError((_) {}),
      );
    }

    final loadFutures = <Future<VideoPlayerController>>[];
    for (final entry in videoEntries) {
      loadFutures.add(
        _ensureVideoController(
          index: entry.key,
          mediaItem: entry.value,
          firstVideoIndex: firstVideoIndex,
        ),
      );
    }

    var acquiredAnyController = false;
    for (final future in loadFutures) {
      try {
        await future;
        acquiredAnyController = true;
      } catch (_) {
        continue;
      }
    }

    if (!mounted) return;

    if (acquiredAnyController) {
      setState(() {
        _videoControllersSignature =
            _videoControllers.length == expectedVideoIndexes.length
                ? signature
                : null;
        _isInitializingVideoControllers = false;
      });
    } else {
      _videoControllersSignature =
          _videoControllers.length == expectedVideoIndexes.length
              ? signature
              : null;
      _isInitializingVideoControllers = false;
    }

    if (firstVideoIndex != null) {
      final controller = _videoControllers[firstVideoIndex];
      if (controller != null && controller.value.isInitialized) {
        await controller.play();
      }
    }
  }

  void _disposeVideoControllers() {
    CommunityVideoControllerCache.instance.releaseAll(
      bucket: AppConstants.communityStorageBucket,
      mediaItems: _videoControllerPaths.values,
    );
    _videoControllers.clear();
    _videoControllerPaths.clear();
    _videoControllerLoadFutures.clear();
  }

  Future<void> _handleRefresh() async {
    // Refresh the post and prepend only brand-new top-level comments while
    // keeping the current detail content visible throughout the refresh.
    final didRefresh = await _viewModel.refreshContentSilently();
    if (!mounted || didRefresh) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ViewConstants.somethingWentWrong.tr()),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _toggleAutoplayMute() async {
    final autoplayIndex = _autoplayVideoIndex;
    if (autoplayIndex == null) return;

    final controller = _videoControllers[autoplayIndex];
    if (controller == null) return;

    final isMuted = !_isAutoplayVideoMuted;
    await controller.setVolume(isMuted ? 0 : 1);

    if (!mounted) return;
    setState(() {
      _isAutoplayVideoMuted = isMuted;
    });
  }

  Future<void> _openVideoViewer(int index) async {
    final post = _viewModel.post ?? widget.initialPost;
    final mediaItems = post?.mediaUrls ?? const <PostMedia>[];
    if (index < 0 || index >= mediaItems.length) return;

    final mediaItem = mediaItems[index];
    var controller = _videoControllers[index];
    if (controller == null) {
      unawaited(
        _ensureVideoController(
          index: index,
          mediaItem: mediaItem,
          firstVideoIndex: _autoplayVideoIndex,
        ),
      );
      controller = CommunityVideoControllerCache.instance.peek(
        bucket: AppConstants.communityStorageBucket,
        mediaItem: mediaItem,
      );
    }

    if (controller == null) return;

    if (controller.value.isInitialized) {
      await controller.pause();
    }
    if (!mounted) return;

    await AppRouter.push(
      context,
      VideoViewerScreen(
        controller: controller,
        ownsController: false,
        mediaItem: mediaItem,
      ),
      transition: RouteTransition.fade,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: theme.surface,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: CustomAppBar(
              title: '',
              showBottomBorder: false,
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _handleRefresh,
              child: AnimatedBuilder(
                animation: _viewModel,
                builder: (context, child) {
                  final post = _viewModel.post ?? widget.initialPost;
                  final highlightedComment = _viewModel.highlightedComment;
                  final isWaitingForPost = post == null &&
                      (_viewModel.isLoadingInitialData ||
                          _viewModel.isLoadingPost);
                  final isWaitingForInitialComments = post != null &&
                      (_viewModel.isLoadingInitialData ||
                          _viewModel.isLoadingPost ||
                          _viewModel.commentsViewModel.isLoading) &&
                      _viewModel.commentsViewModel.comments.isEmpty &&
                      highlightedComment == null;

                  // Once the post or first batch of comments is ready, render
                  // immediately instead of waiting for the full notification
                  // highlight chain to finish resolving.
                  if (isWaitingForPost || isWaitingForInitialComments) {
                    return _buildLoadingBody(post);
                  }

                  if (post == null) {
                    return ListView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: Center(
                            child: TranslatedText(
                              ViewConstants.noPosts,
                              style: theme.themeData.textTheme.bodyMedium
                                  ?.copyWith(
                                color: theme.subText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  _ensureVideoControllers(post);
                  return _buildBody(theme, post);
                },
              ),
            ),
          ),
          _buildBottomInput(context, theme),
        ],
      ),
    );
  }

  Widget _buildLoadingBody(Post? post) {
    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(bottom: AppConstants.gap12Px.h),
      itemCount: 6,
      itemBuilder: (context, index) {
        if (index == 0) {
          if (post == null) {
            return const SkeletonPostCard();
          }
          _ensureVideoControllers(post);
          return _buildPostCard(post);
        }
        return const SkeletonCommentCard();
      },
    );
  }

  Widget _buildPostCard(Post post) {
    return PostCard(
      post: post,
      viewModel: _viewModel.feedViewModel,
      onCommentTap: () => _commentFocusNode.requestFocus(),
      onPostDeleted: () => AppRouter.pop(context),
      heroTagPrefix: 'detail_image_',
      isDetailView: true,
      videoControllers: _videoControllers,
      autoplayVideoIndex: _autoplayVideoIndex,
      isAutoplayVideoMuted: _isAutoplayVideoMuted,
      onAutoplayMuteToggle: _toggleAutoplayMute,
      onVideoTap: _openVideoViewer,
    );
  }

  Widget _buildBody(BaseTheme theme, Post post) {
    final comments = _viewModel.commentsForDisplay;
    final highlightedComment = _viewModel.highlightedComment;
    final hasHighlightedSlot =
        _viewModel.expectsHighlightedComment && highlightedComment != null;

    if (comments.isEmpty &&
        highlightedComment == null &&
        !_viewModel.commentsViewModel.isLoading) {
      return CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _buildPostCard(post),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: TranslatedText(
                ViewConstants.noComments,
                style: theme.themeData.textTheme.bodyMedium?.copyWith(
                  color: theme.subText,
                ),
              ),
            ),
          ),
        ],
      );
    }

    final commentStartIndex = 1 + (hasHighlightedSlot ? 1 : 0);

    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(bottom: AppConstants.gap12Px.h),
      itemCount: commentStartIndex +
          comments.length +
          (_viewModel.commentsViewModel.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildPostCard(post),
              Divider(
                height: 1,
                thickness: 1,
                color: theme.dividerColor,
              ),
              Gap(AppConstants.gap16Px.h),
            ],
          );
        }

        if (hasHighlightedSlot && index == 1) {
          return _buildHighlightedComment(theme, highlightedComment);
        }

        final commentIndex = index - commentStartIndex;

        if (commentIndex >= comments.length) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: AppConstants.gap12Px.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 14.w,
                  height: 14.w,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.subText,
                  ),
                ),
                SizedBox(width: AppConstants.gap8Px.w),
                TranslatedText(
                  ViewConstants.loadingMore,
                  style: TextStyle(
                    fontSize: AppConstants.font12Px.f,
                    color: theme.subText,
                  ),
                ),
              ],
            ),
          );
        }

        return _buildCommentItem(theme, comments[commentIndex]);
      },
    );
  }

  Widget _buildHighlightedComment(BaseTheme theme, PostComment comment) {
    return _buildHighlightedCommentContainer(
      _buildCommentItem(theme, comment, isHighlighted: true),
    );
  }

  Widget _buildHighlightedCommentContainer(Widget child) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(seconds: 1),
      tween: Tween<double>(begin: 1, end: 0),
      builder: (context, opacity, child) {
        return Container(
          color: const Color(0xFFF0FDFD).withAlpha((opacity * 255).round()),
          child: child,
        );
      },
      child: child,
    );
  }

  Widget _buildCommentItem(
    BaseTheme theme,
    PostComment comment, {
    bool isHighlighted = false,
  }) {
    final author = _viewModel.commentsViewModel.authors[comment.authorId];
    final authorName = author?['name'] as String? ??
        comment.authorName ??
        ViewConstants.unknown.tr();
    final authorPhotoUrl =
        author?['photo_url'] as String? ?? comment.authorPhotoUrl;

    final replies = comment.id != null
        ? _viewModel.filteredRepliesForComment(comment.id!)
        : <PostComment>[];
    final highlightedReply = comment.id != null
        // Reply notifications keep the parent pinned as the top-level
        // highlight, then surface the reply inside that parent's replies.
        ? _viewModel.highlightedReplyForComment(comment.id!)
        : null;
    final isLoadingReplies = comment.id != null &&
        _viewModel.commentsViewModel.isLoadingRepliesFor(comment.id!);
    final visibleRepliesCount =
        replies.length + (highlightedReply != null ? 1 : 0);
    final remainingRepliesCount = (comment.repliesCount - visibleRepliesCount)
        .clamp(0, comment.repliesCount)
        .toInt();
    final hasMoreReplies = remainingRepliesCount > 0 &&
        _viewModel.commentsViewModel.hasMoreRepliesFor(comment);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommentCard(
          comment: comment,
          authorName: authorName,
          authorPhotoUrl: authorPhotoUrl,
          onLikeTap: comment.id != null
              ? isHighlighted
                  ? () => _viewModel.toggleHighlightedCommentLike()
                  : () => _viewModel.commentsViewModel.toggleLike(comment.id!)
              : null,
          onReplyTap: comment.id != null && comment.parentId == null
              ? () => _startReply(comment.id!, authorName)
              : null,
          onMoreTap: _isOwnComment(comment.authorId) && comment.id != null
              ? () => _showCommentOptions(
                    context,
                    comment.id!,
                    parentId: comment.parentId,
                    clearHighlightedOnDelete: isHighlighted,
                  )
              : null,
        ),
        if (highlightedReply != null && comment.id != null)
          _buildReplyItem(
            parentCommentId: comment.id!,
            reply: highlightedReply,
            isHighlighted: true,
          ),
        if (replies.isNotEmpty)
          ...replies.map((reply) {
            return _buildReplyItem(
              parentCommentId: comment.id!,
              reply: reply,
            );
          }),
        if (isLoadingReplies)
          Container(
            padding: EdgeInsets.only(left: 56.w),
            height: 24.h,
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 16.w,
              height: 16.w,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.subText,
              ),
            ),
          ),
        if (!isLoadingReplies && hasMoreReplies)
          _buildViewRepliesButton(
            theme,
            comment,
            remainingRepliesCount: remainingRepliesCount,
          ),
      ],
    );
  }

  Widget _buildReplyItem({
    required int parentCommentId,
    required PostComment reply,
    bool isHighlighted = false,
  }) {
    final replyAuthor = _viewModel.commentsViewModel.authors[reply.authorId];
    final replyAuthorName = replyAuthor?['name'] as String? ??
        reply.authorName ??
        ViewConstants.unknown.tr();
    final replyAuthorPhotoUrl =
        replyAuthor?['photo_url'] as String? ?? reply.authorPhotoUrl;

    final replyCard = Padding(
      padding: EdgeInsets.only(left: 40.w),
      child: CommentCard(
        comment: reply,
        authorName: replyAuthorName,
        authorPhotoUrl: replyAuthorPhotoUrl,
        onLikeTap: reply.id != null
            ? () => _viewModel.commentsViewModel.toggleReplyLike(
                  parentCommentId,
                  reply.id!,
                )
            : null,
        onMoreTap: _isOwnComment(reply.authorId) && reply.id != null
            ? () => _showCommentOptions(
                  context,
                  reply.id!,
                  parentId: parentCommentId,
                  clearHighlightedOnDelete: isHighlighted,
                )
            : null,
      ),
    );

    return isHighlighted
        ? _buildHighlightedCommentContainer(replyCard)
        : replyCard;
  }

  Widget _buildViewRepliesButton(
    BaseTheme theme,
    PostComment comment, {
    required int remainingRepliesCount,
  }) {
    final replies =
        _viewModel.commentsViewModel.getRepliesForComment(comment.id!);
    final text = replies.isEmpty
        ? (remainingRepliesCount == 1
            ? ViewConstants.viewOneReply.tr()
            : ViewConstants.viewReplies.tr(
                args: [remainingRepliesCount.toString()],
              ))
        : ViewConstants.viewMoreReplies.tr();

    return GestureDetector(
      onTap: () => _viewModel.commentsViewModel.loadReplies(comment.id!),
      child: Container(
        padding: EdgeInsets.only(left: 56.w),
        height: 24.h,
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Container(
              width: 24.w,
              height: 1,
              color: theme.subText.withAlpha(128),
            ),
            SizedBox(width: AppConstants.gap8Px.w),
            Text(
              text,
              style: TextStyle(
                fontSize: AppConstants.font12Px.f,
                fontWeight: FontWeight.w600,
                color: theme.subText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReplyIndicator(BaseTheme theme) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppConstants.gap16Px.w,
        vertical: AppConstants.gap8Px.h,
      ),
      color: theme.dividerColor.withAlpha(77),
      child: Row(
        children: [
          Expanded(
            child: Text(
              ViewConstants.replyingTo.tr(args: [_replyingToAuthorName ?? '']),
              style: TextStyle(
                fontSize: AppConstants.font12Px.f,
                color: theme.subText,
              ),
            ),
          ),
          GestureDetector(
            onTap: _cancelReply,
            child: Icon(Icons.close, size: 16.d, color: theme.subText),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomInput(BuildContext context, BaseTheme theme) {
    return ActionInputTile(
      controller: _commentController,
      focusNode: _commentFocusNode,
      hintText: ViewConstants.addCommentPlaceholder.tr(),
      actionText: ViewConstants.commentAction,
      onActionPressed: !_canPost ? null : () => _handleComment(context),
      onAttachmentPressed: _selectedImage != null ? null : _openGallery,
      topChildren: [
        if (_replyingToCommentId != null) _buildReplyIndicator(theme),
        if (_selectedImage != null) _buildImagePreview(context, theme),
      ],
    );
  }

  Widget _buildImagePreview(BuildContext context, BaseTheme theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Container(
          margin: EdgeInsets.symmetric(
            horizontal: AppConstants.gap16Px.w,
            vertical: AppConstants.gap8Px.h,
          ),
          width: 100.d,
          height: 100.d,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radius10Px),
            color: theme.dividerColor,
          ),
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppConstants.radius10Px),
                child: _selectedImage != null
                    ? Image.file(
                        File(_selectedImage!.path),
                        width: 100.d,
                        height: 100.d,
                        fit: BoxFit.cover,
                      )
                    : SizedBox.shrink(),
              ),
              if (_isCompressing)
                Container(
                  width: 100.d,
                  height: 100.d,
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.circular(AppConstants.radius10Px),
                    color: Colors.black.withAlpha(128),
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 40.d,
                      height: 40.d,
                      child: CircularProgressIndicator(
                        value: _compressionProgress,
                        strokeWidth: 1,
                        color: theme.white,
                        backgroundColor: theme.white.withAlpha(51),
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 4.h,
                right: 4.w,
                child: GestureDetector(
                  onTap: _removeImage,
                  child: Container(
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(128),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 16.d,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
      _compressedImagePath = null;
      _preparedCommentImageUploadSlot = null;
      _isCompressing = false;
      _compressionProgress = 0.0;
    });
  }

  Future<void> _openGallery() async {
    await pickImageFromGallery(
      onImagePicked: (XFile image) async {
        await _handleImageSelected(image);
      },
    );
  }

  Future<void> _handleImageSelected(XFile image) async {
    if (_selectedImage != null) return;

    final preparedUploadSlot = _createPreparedCommentImageUploadSlot();

    if (mounted) {
      setState(() {
        _selectedImage = image;
        _preparedCommentImageUploadSlot = preparedUploadSlot;
        _isCompressing = true;
        _compressionProgress = 0.0;
      });
    }

    final stopwatch = Stopwatch()..start();
    StreamSubscription? progressSubscription;
    bool compressionCompleted = false;

    progressSubscription = Stream.periodic(
      const Duration(milliseconds: 50),
      (i) {
        final elapsed = stopwatch.elapsedMilliseconds;
        const targetDuration = 2000;
        if (elapsed < targetDuration) {
          return elapsed / targetDuration;
        }
        return 1.0;
      },
    ).listen((progress) {
      if (mounted && !compressionCompleted) {
        setState(() {
          _compressionProgress = progress;
        });
      }
    });

    try {
      final originalFile = File(image.path);
      final compressedFile = await compressImage(originalFile);
      compressionCompleted = true;

      await progressSubscription.cancel();
      stopwatch.stop();

      final elapsed = stopwatch.elapsedMilliseconds;
      final remainingTime = 2000 - elapsed;

      if (mounted) {
        setState(() {
          _compressionProgress = 1.0;
        });
      }

      if (remainingTime > 0) {
        await Future.delayed(Duration(milliseconds: remainingTime + 200));
      } else {
        await Future.delayed(const Duration(milliseconds: 200));
      }

      if (mounted && _selectedImage?.path == image.path) {
        setState(() {
          _compressedImagePath = compressedFile.path;
          _isCompressing = false;
          _compressionProgress = 0.0;
        });
      }
    } catch (_) {
      compressionCompleted = true;
      await progressSubscription.cancel();
      stopwatch.stop();

      if (mounted && _selectedImage?.path == image.path) {
        setState(() {
          _isCompressing = false;
          _compressionProgress = 0.0;
        });
      }
    }
  }

  PreparedStorageUploadSlot? _createPreparedCommentImageUploadSlot() {
    final authId = context.read<AuthViewModel>().appUser?.authId;
    if (authId == null || authId.isEmpty) {
      return null;
    }

    final slotKey = DateTime.now().microsecondsSinceEpoch.toString();
    final filePath = CommunityStoragePaths.commentDraftMedia(
      authId: authId,
      draftId: slotKey,
    );
    const contentType = 'image/webp';

    return PreparedStorageUploadSlot(
      filePath: filePath,
      contentType: contentType,
      reservationFuture: sl<StorageRepository>().prepareUpload(
        bucket: AppConstants.communityStorageBucket,
        filePath: filePath,
        contentType: contentType,
      ),
    );
  }

  Future<void> _handleComment(BuildContext context) async {
    final content = _commentController.text.trim();
    if (content.isEmpty && _selectedImage == null) return;

    FocusScope.of(context).unfocus();

    final imagePath = _compressedImagePath ?? _selectedImage?.path;
    final parentId = _replyingToCommentId;

    // Read user data from AuthViewModel
    final authViewModel = context.read<AuthViewModel>();
    final appUser = authViewModel.appUser;

    // Local list to hold image info (dimension reading)
    List<PostMedia>? localMedia;

    if (imagePath != null) {
      final file = File(imagePath);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        final width = frame.image.width.toDouble();
        final height = frame.image.height.toDouble();

        localMedia = [
          PostMedia(
              url: imagePath, height: height.toInt(), width: width.toInt())
        ];
      }
    }

    final optimisticComment = PostComment(
      id: DateTime.now()
          .millisecondsSinceEpoch, // fake ID for optimistic render
      postId: widget.postId,
      authorId: appUser?.id ?? 0,
      authorName: appUser?.name,
      authorPhotoUrl: appUser?.photoUrl,
      authorTier: appUser?.tier ?? UserTier.free,
      parentId: parentId,
      content: content,
      mediaUrls: localMedia,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      likesCount: 0,
      isLikedByMe: false,
      repliesCount: 0,
      isUploading: true,
    );

    // Call background method (it now returns void)
    _viewModel.commentsViewModel.createComment(
      optimisticComment: optimisticComment,
      imagePath: imagePath,
      preparedImageUploadSlot: _preparedCommentImageUploadSlot,
      parentId: parentId,
    );

    if (mounted) {
      _commentController.clear();
      setState(() {
        _selectedImage = null;
        _compressedImagePath = null;
        _preparedCommentImageUploadSlot = null;
        _isCompressing = false;
        _compressionProgress = 0.0;
        _replyingToCommentId = null;
        _replyingToAuthorName = null;
      });
    }
  }
}
