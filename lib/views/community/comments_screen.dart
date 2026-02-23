import 'dart:async';
import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';

import '../../config/theme/base.dart';
import '../../core/resources/data_state.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../data/repositories/remote/storage/storage_repository.dart';
import '../../injection_container.dart';
import '../../models/post_models.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/comments_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_drag_handle.dart';
import '../../widgets/community_feed_widgets/comment_card.dart';
import '../../widgets/community_feed_widgets/skeleton_comment_card.dart';
import '../mixins/image_editor.dart';
import '../mixins/image_picker.dart';
import '../sheets/comment_options_sheet.dart';

class CommentsScreen extends StatefulWidget {
  final int postId;

  const CommentsScreen({
    super.key,
    required this.postId,
  });

  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen>
    with ImagePickerMixin, ImageEditorMixin {
  late final CommentsViewModel _viewModel;
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  ScrollController? _scrollController;
  bool _hasText = false;
  XFile? _selectedImage;
  bool _isCompressing = false;
  double _compressionProgress = 0.0;
  String? _compressedImagePath;
  int? _replyingToCommentId;
  String? _replyingToAuthorName;

  @override
  void initState() {
    super.initState();
    final authViewModel = context.read<AuthViewModel>();
    _viewModel = CommentsViewModel(
      sl<PostRepository>(),
      authViewModel,
      sl<StorageRepository>(),
      widget.postId,
    );
    _commentController.addListener(_onTextChanged);
    _loadInitialComments();
  }

  void _onTextChanged() {
    setState(() {
      _hasText = _commentController.text.trim().isNotEmpty;
    });
  }

  bool get _canPost => _hasText || _selectedImage != null;

  @override
  void dispose() {
    _scrollController?.removeListener(_onScroll);
    _commentController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  void _loadInitialComments() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _viewModel.loadComments(refresh: true);
    });
  }

  void _onScroll() {
    if (_scrollController != null &&
        _scrollController!.hasClients &&
        _scrollController!.position.pixels >=
            _scrollController!.position.maxScrollExtent * 0.9) {
      final comments = _viewModel.comments;
      if (comments.isNotEmpty) {
        _viewModel.loadMoreIfNeeded(comments.length - 30);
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

  void _showCommentOptions(BuildContext context, int commentId,
      {int? parentId}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentOptionsSheet(
        onDelete: () => _viewModel.deleteComment(commentId, parentId: parentId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    return NotificationListener<DraggableScrollableNotification>(
      onNotification: (notification) {
        if (notification.extent <= 0.0) {
          AppRouter.pop(context);
        }
        return false;
      },
      child: DraggableScrollableSheet(
        initialChildSize: 1.0,
        minChildSize: 0.0,
        maxChildSize: 1.0,
        snap: true,
        expand: false,
        builder: (context, scrollController) {
          _scrollController = scrollController;
          _scrollController?.addListener(_onScroll);
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Scaffold(
              backgroundColor: theme.surface,
              body: Column(
                children: [
                  CustomDragHandle(),
                  CustomAppBar(title: ViewConstants.comments),
                  Expanded(
                    child: AnimatedBuilder(
                      animation: _viewModel,
                      builder: (context, child) {
                        // if (_viewModel.isLoading &&
                        //     _viewModel.comments.isEmpty) {
                        if (true) {
                          return ListView.builder(
                            controller: scrollController,
                            padding: EdgeInsets.symmetric(
                                vertical: AppConstants.gap12Px.h),
                            itemCount: 5,
                            itemBuilder: (context, index) =>
                                const SkeletonCommentCard(),
                          );
                        }

                        if (_viewModel.comments.isEmpty &&
                            !_viewModel.isLoading) {
                          return Center(
                            child: TranslatedText(
                              ViewConstants.noPosts,
                              style: theme.themeData.textTheme.bodyMedium
                                  ?.copyWith(
                                color: theme.subText,
                              ),
                            ),
                          );
                        }

                        return _buildCommentsList(
                            theme, _viewModel, scrollController);
                      },
                    ),
                  ),
                  _buildBottomInput(context, theme),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCommentsList(
    BaseTheme theme,
    CommentsViewModel viewModel,
    ScrollController scrollController,
  ) {
    final comments = viewModel.comments;

    return ListView.builder(
      controller: scrollController,
      padding: EdgeInsets.symmetric(vertical: AppConstants.gap12Px.h),
      itemCount: comments.length + (viewModel.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= comments.length) {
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

        return _buildCommentItem(theme, comments[index]);
      },
    );
  }

  Widget _buildCommentItem(BaseTheme theme, PostComment comment) {
    final author = _viewModel.authors[comment.authorId];
    final authorName = author?['name'] as String? ?? ViewConstants.unknown.tr();
    final authorPhotoUrl = author?['photo_url'] as String?;

    final replies = comment.id != null
        ? _viewModel.getRepliesForComment(comment.id!)
        : <PostComment>[];
    final isLoadingReplies =
        comment.id != null && _viewModel.isLoadingRepliesFor(comment.id!);
    final hasMoreReplies = _viewModel.hasMoreRepliesFor(comment);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommentCard(
          comment: comment,
          authorName: authorName,
          authorPhotoUrl: authorPhotoUrl,
          onLikeTap: comment.id != null
              ? () => _viewModel.toggleLike(comment.id!)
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
            final replyAuthor = _viewModel.authors[reply.authorId];
            final replyAuthorName =
                replyAuthor?['name'] as String? ?? ViewConstants.unknown.tr();
            final replyAuthorPhotoUrl = replyAuthor?['photo_url'] as String?;
            return Padding(
              padding: EdgeInsets.only(left: 40.w),
              child: CommentCard(
                comment: reply,
                authorName: replyAuthorName,
                authorPhotoUrl: replyAuthorPhotoUrl,
                onLikeTap: reply.id != null
                    ? () => _viewModel.toggleReplyLike(comment.id!, reply.id!)
                    : null,
                onMoreTap: _isOwnComment(reply.authorId) && reply.id != null
                    ? () => _showCommentOptions(context, reply.id!,
                        parentId: comment.id)
                    : null,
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
    );
  }

  Widget _buildViewRepliesButton(BaseTheme theme, PostComment comment) {
    final replies = _viewModel.getRepliesForComment(comment.id!);
    final remainingCount = comment.repliesCount - replies.length;
    final text = replies.isEmpty
        ? (remainingCount == 1
            ? ViewConstants.viewOneReply.tr()
            : ViewConstants.viewReplies.tr(args: [remainingCount.toString()]))
        : ViewConstants.viewMoreReplies.tr();

    return GestureDetector(
      onTap: () => _viewModel.loadReplies(comment.id!),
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
            animation: _viewModel,
            builder: (context, child) {
              return CustomButton(
                text: ViewConstants.postAction,
                onPressed: _viewModel.isCreating || !_canPost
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
            vertical: AppConstants.gap12Px.h),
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
        final targetDuration = 2000;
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
    } catch (e) {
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
    final result = await _viewModel.createComment(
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
