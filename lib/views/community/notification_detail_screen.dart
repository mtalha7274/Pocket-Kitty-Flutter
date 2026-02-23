import 'dart:async';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/resources/data_state.dart';
import '../../core/utils/enums.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../data/repositories/remote/storage/storage_repository.dart';
import '../../injection_container.dart';
import '../../models/post_models.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/comments_view_model.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/community_feed_widgets/comment_card.dart';
import '../../widgets/community_feed_widgets/post_card.dart';
import '../../widgets/community_feed_widgets/skeleton_comment_card.dart';
import '../../widgets/community_feed_widgets/skeleton_post_card.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/translated_text.dart';
import '../mixins/image_editor.dart';
import '../mixins/image_picker.dart';
import '../sheets/comment_options_sheet.dart';

class NotificationDetailScreen extends StatefulWidget {
  final int postId;
  final NotificationType notificationType;
  final int? targetCommentId;
  final int? parentCommentId;
  final VoidCallback? onOpened;

  const NotificationDetailScreen({
    super.key,
    required this.postId,
    required this.notificationType,
    this.targetCommentId,
    this.parentCommentId,
    this.onOpened,
  });

  @override
  State<NotificationDetailScreen> createState() =>
      _NotificationDetailScreenState();
}

class _NotificationDetailScreenState extends State<NotificationDetailScreen>
    with ImagePickerMixin, ImageEditorMixin {
  late final CommentsViewModel _commentsViewModel;
  late final CommunityFeedViewModel _feedViewModel;
  late final PostRepository _postRepository;
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _commentKeys = {};
  final Map<int, GlobalKey> _replyKeys = {};

  bool _hasText = false;
  XFile? _selectedImage;
  bool _isCompressing = false;
  double _compressionProgress = 0.0;
  String? _compressedImagePath;
  int? _replyingToCommentId;
  String? _replyingToAuthorName;
  bool _isLoadingPost = true;
  bool _isAutoScrolling = false;
  bool _hasAutoScrolled = false;
  int? _resolvedParentCommentId;

  @override
  void initState() {
    super.initState();
    final authViewModel = context.read<AuthViewModel>();
    _postRepository = sl<PostRepository>();
    _commentsViewModel = CommentsViewModel(
      _postRepository,
      authViewModel,
      sl<StorageRepository>(),
      widget.postId,
    );
    _feedViewModel = CommunityFeedViewModel(_postRepository, sl());

    _commentController.addListener(_onTextChanged);
    _scrollController.addListener(_onScroll);
    _commentsViewModel.addListener(_onCommentsUpdated);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onOpened?.call();
    });
    _loadInitialData();
  }

  @override
  void dispose() {
    _commentsViewModel.removeListener(_onCommentsUpdated);
    _commentController.dispose();
    _commentFocusNode.dispose();
    _scrollController.dispose();
    _commentsViewModel.dispose();
    _feedViewModel.dispose();
    super.dispose();
  }

  bool get _canPost => _hasText || _selectedImage != null;

  bool get _shouldAutoScroll {
    return widget.targetCommentId != null &&
        widget.notificationType != NotificationType.postLike &&
        widget.notificationType != NotificationType.system;
  }

  void _onTextChanged() {
    setState(() {
      _hasText = _commentController.text.trim().isNotEmpty;
    });
  }

  void _onCommentsUpdated() {
    if (!_hasAutoScrolled &&
        _shouldAutoScroll &&
        !_commentsViewModel.isLoading) {
      _attemptAutoScroll();
    }
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadPost(),
      _commentsViewModel.loadComments(refresh: true),
    ]);

    if (_shouldAutoScroll) {
      await _attemptAutoScroll();
    }
  }

  Future<void> _loadPost() async {
    final result = await _postRepository.getPostById(widget.postId);
    if (!mounted) return;

    if (result is DataSuccess && result.data != null) {
      _feedViewModel.upsertPost(result.data!);
    }

    setState(() {
      _isLoadingPost = false;
    });
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent * 0.9) {
      final comments = _commentsViewModel.comments;
      if (comments.isNotEmpty) {
        _commentsViewModel.loadMoreIfNeeded(comments.length - 15);
      }
    }
  }

  Future<void> _attemptAutoScroll() async {
    if (_hasAutoScrolled || _isAutoScrolling || !_shouldAutoScroll) {
      return;
    }

    final targetCommentId = widget.targetCommentId;
    if (targetCommentId == null) return;

    _isAutoScrolling = true;

    await _resolveParentCommentIdIfNeeded(targetCommentId);

    final parentCommentId = widget.parentCommentId ?? _resolvedParentCommentId;

    if (parentCommentId == null) {
      final topLevelLoaded =
          await _ensureTopLevelCommentLoaded(targetCommentId);
      if (topLevelLoaded) {
        await _scrollToComment(targetCommentId);
        _hasAutoScrolled = true;
      }
    } else {
      final parentLoaded = await _ensureTopLevelCommentLoaded(parentCommentId);
      if (parentLoaded) {
        await _commentsViewModel.loadRepliesUntilFound(
          parentCommentId,
          targetCommentId,
        );

        final hasReply = _commentsViewModel
            .getRepliesForComment(parentCommentId)
            .any((reply) => reply.id == targetCommentId);

        if (hasReply) {
          await _scrollToReply(parentCommentId, targetCommentId);
          _hasAutoScrolled = true;
        }
      }
    }

    _isAutoScrolling = false;
  }

  Future<void> _resolveParentCommentIdIfNeeded(int targetCommentId) async {
    if (widget.parentCommentId != null || _resolvedParentCommentId != null) {
      return;
    }

    final topLevelCommentExists = _commentsViewModel.comments
        .any((comment) => comment.id == targetCommentId);
    if (topLevelCommentExists) return;

    final result = await _postRepository.getCommentById(targetCommentId);
    if (!mounted) return;

    if (result is DataSuccess && result.data != null) {
      _resolvedParentCommentId = result.data!.parentId;
    }
  }

  Future<bool> _ensureTopLevelCommentLoaded(int commentId) async {
    if (_commentsViewModel.comments.any((comment) => comment.id == commentId)) {
      return true;
    }

    while (_commentsViewModel.hasMore) {
      await _commentsViewModel.loadMoreComments();

      if (_commentsViewModel.comments
          .any((comment) => comment.id == commentId)) {
        return true;
      }
    }

    return false;
  }

  Future<void> _scrollToComment(int commentId) async {
    final key = _commentKey(commentId);

    for (var attempt = 0; attempt < 4; attempt++) {
      final keyContext = key.currentContext;
      if (keyContext != null) {
        if (!keyContext.mounted) return;
        await Scrollable.ensureVisible(
          keyContext,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignment: 0.1,
        );
        return;
      }

      final index = _commentsViewModel.comments.indexWhere(
        (comment) => comment.id == commentId,
      );

      if (_scrollController.hasClients && index >= 0) {
        final estimatedOffset = (220.h + index * 120.h)
            .clamp(0.0, _scrollController.position.maxScrollExtent);
        await _scrollController.animateTo(
          estimatedOffset,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }

      await Future.delayed(const Duration(milliseconds: 120));
    }
  }

  Future<void> _scrollToReply(int parentCommentId, int replyId) async {
    await _scrollToComment(parentCommentId);

    final replyKey = _replyKey(replyId);

    for (var attempt = 0; attempt < 4; attempt++) {
      final keyContext = replyKey.currentContext;
      if (keyContext != null) {
        if (!keyContext.mounted) return;
        await Scrollable.ensureVisible(
          keyContext,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignment: 0.1,
        );
        return;
      }

      await Future.delayed(const Duration(milliseconds: 120));
    }
  }

  GlobalKey _commentKey(int commentId) {
    return _commentKeys.putIfAbsent(commentId, () => GlobalKey());
  }

  GlobalKey _replyKey(int replyId) {
    return _replyKeys.putIfAbsent(replyId, () => GlobalKey());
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

  void _showCommentOptions(BuildContext context, int commentId,
      {int? parentId}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentOptionsSheet(
        onDelete: () =>
            _commentsViewModel.deleteComment(commentId, parentId: parentId),
      ),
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
            child: AnimatedBuilder(
              animation: Listenable.merge([_feedViewModel, _commentsViewModel]),
              builder: (context, child) {
                if (_isLoadingPost ||
                    (_commentsViewModel.isLoading &&
                        _commentsViewModel.comments.isEmpty)) {
                  return ListView.builder(
                    controller: _scrollController,
                    padding: EdgeInsets.symmetric(
                      vertical: AppConstants.gap12Px.h,
                    ),
                    itemCount: 6,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return const SkeletonPostCard();
                      }
                      return const SkeletonCommentCard();
                    },
                  );
                }

                return _buildBody(theme);
              },
            ),
          ),
          _buildBottomInput(context, theme),
        ],
      ),
    );
  }

  Widget _buildBody(BaseTheme theme) {
    final comments = _commentsViewModel.comments;
    final post = _feedViewModel.getPostById(widget.postId);

    if (post == null) {
      return Center(
        child: TranslatedText(
          ViewConstants.noPosts,
          style: theme.themeData.textTheme.bodyMedium?.copyWith(
            color: theme.subText,
          ),
        ),
      );
    }

    if (comments.isEmpty && !_commentsViewModel.isLoading) {
      return ListView(
        controller: _scrollController,
        children: [
          PostCard(
            post: post,
            viewModel: _feedViewModel,
            onCommentTap: () => _commentFocusNode.requestFocus(),
            onPostDeleted: () => AppRouter.pop(context),
          ),
          Container(
            padding: EdgeInsets.symmetric(vertical: AppConstants.gap32Px.h),
            alignment: Alignment.center,
            child: TranslatedText(
              ViewConstants.noPosts,
              style: theme.themeData.textTheme.bodyMedium?.copyWith(
                color: theme.subText,
              ),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.symmetric(vertical: AppConstants.gap12Px.h),
      itemCount:
          1 + comments.length + (_commentsViewModel.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) {
          return PostCard(
            post: post,
            viewModel: _feedViewModel,
            onCommentTap: () => _commentFocusNode.requestFocus(),
            onPostDeleted: () => AppRouter.pop(context),
          );
        }

        final commentIndex = index - 1;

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

  Widget _buildCommentItem(BaseTheme theme, PostComment comment) {
    final author = _commentsViewModel.authors[comment.authorId];
    final authorName = author?['name'] as String? ?? ViewConstants.unknown.tr();
    final authorPhotoUrl = author?['photo_url'] as String?;

    final replies = comment.id != null
        ? _commentsViewModel.getRepliesForComment(comment.id!)
        : <PostComment>[];
    final isLoadingReplies = comment.id != null &&
        _commentsViewModel.isLoadingRepliesFor(comment.id!);
    final hasMoreReplies = _commentsViewModel.hasMoreRepliesFor(comment);

    return Container(
      key: comment.id != null ? _commentKey(comment.id!) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CommentCard(
            comment: comment,
            authorName: authorName,
            authorPhotoUrl: authorPhotoUrl,
            onLikeTap: comment.id != null
                ? () => _commentsViewModel.toggleLike(comment.id!)
                : null,
            onReplyTap: comment.id != null
                ? () => _startReply(comment.id!, authorName)
                : null,
            onMoreTap: _isOwnComment(comment.authorId) && comment.id != null
                ? () => _showCommentOptions(context, comment.id!)
                : null,
          ),
          if (replies.isNotEmpty)
            ...replies.map((reply) {
              final replyAuthor = _commentsViewModel.authors[reply.authorId];
              final replyAuthorName =
                  replyAuthor?['name'] as String? ?? ViewConstants.unknown.tr();
              final replyAuthorPhotoUrl = replyAuthor?['photo_url'] as String?;
              return Container(
                key: reply.id != null ? _replyKey(reply.id!) : null,
                child: Padding(
                  padding: EdgeInsets.only(left: 40.w),
                  child: CommentCard(
                    comment: reply,
                    authorName: replyAuthorName,
                    authorPhotoUrl: replyAuthorPhotoUrl,
                    onLikeTap: reply.id != null
                        ? () => _commentsViewModel.toggleReplyLike(
                              comment.id!,
                              reply.id!,
                            )
                        : null,
                    onMoreTap: _isOwnComment(reply.authorId) && reply.id != null
                        ? () => _showCommentOptions(
                              context,
                              reply.id!,
                              parentId: comment.id,
                            )
                        : null,
                  ),
                ),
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
            _buildViewRepliesButton(theme, comment),
        ],
      ),
    );
  }

  Widget _buildViewRepliesButton(BaseTheme theme, PostComment comment) {
    final replies = _commentsViewModel.getRepliesForComment(comment.id!);
    final remainingCount = comment.repliesCount - replies.length;
    final text = replies.isEmpty
        ? (remainingCount == 1
            ? ViewConstants.viewOneReply.tr()
            : ViewConstants.viewReplies.tr(args: [remainingCount.toString()]))
        : ViewConstants.viewMoreReplies.tr();

    return GestureDetector(
      onTap: () => _commentsViewModel.loadReplies(comment.id!),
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
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.dividerColor),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyingToCommentId != null) _buildReplyIndicator(theme),
          if (_selectedImage != null) _buildImagePreview(context, theme),
          _buildTextField(context, theme),
          _buildGalleryAndPostButton(theme),
          Gap(MediaQuery.paddingOf(context).bottom / 2)
        ],
      ),
    );
  }

  Container _buildGalleryAndPostButton(BaseTheme theme) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap8Px.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: _selectedImage != null ? null : _openGallery,
            icon: Icon(
              Icons.image,
              size: 24.d,
              color: _selectedImage != null
                  ? theme.primary.withAlpha(100)
                  : theme.primary,
            ),
            style: IconButton.styleFrom(
              backgroundColor: Colors.transparent,
            ),
          ),
          AnimatedBuilder(
            animation: _commentsViewModel,
            builder: (context, child) {
              return CustomButton(
                text: ViewConstants.postAction,
                onPressed: _commentsViewModel.isCreating || !_canPost
                    ? null
                    : () => _handleComment(context),
                width: null,
                height: 32.h,
                padding:
                    EdgeInsets.symmetric(horizontal: AppConstants.gap20Px.w),
                borderRadius: BorderRadius.circular(AppConstants.radiusMax),
                textStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: AppConstants.font14Px.f,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(BuildContext context, BaseTheme theme) {
    return TextField(
      controller: _commentController,
      focusNode: _commentFocusNode,
      onTapOutside: (event) {
        FocusScope.of(context).unfocus();
      },
      minLines: 1,
      maxLines: 3,
      decoration: InputDecoration(
        hintText: ViewConstants.addCommentPlaceholder.tr(),
        hintStyle: TextStyle(
          color: theme.inputHint,
          fontSize: AppConstants.font14Px.f,
        ),
        border: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap16Px.w,
          vertical: AppConstants.gap12Px.h,
        ),
      ),
      style: TextStyle(
        color: theme.primaryText,
        fontSize: AppConstants.font14Px.f,
      ),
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

    if (mounted) {
      setState(() {
        _selectedImage = image;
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

      if (mounted) {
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

      if (mounted) {
        setState(() {
          _isCompressing = false;
          _compressionProgress = 0.0;
        });
      }
    }
  }

  Future<void> _handleComment(BuildContext context) async {
    final content = _commentController.text.trim();
    if (content.isEmpty && _selectedImage == null) return;

    FocusScope.of(context).unfocus();

    final imagePath = _compressedImagePath ?? _selectedImage?.path;
    final parentId = _replyingToCommentId;
    final result = await _commentsViewModel.createComment(
      content: content,
      imagePath: imagePath,
      parentId: parentId,
    );

    if (result is DataSuccess && mounted) {
      _commentController.clear();
      setState(() {
        _selectedImage = null;
        _compressedImagePath = null;
        _isCompressing = false;
        _compressionProgress = 0.0;
        _replyingToCommentId = null;
        _replyingToAuthorName = null;
      });
    }
  }
}
