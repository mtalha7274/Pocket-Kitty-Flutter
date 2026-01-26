import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/core/constants/app_assets.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../config/theme/fonts.dart';
import '../../config/theme/base.dart';
import '../../core/resources/data_state.dart';
import '../../core/utils/time_utils.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../injection_container.dart';
import '../../models/post_models.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/comments_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_drag_handle.dart';

class CommentsScreen extends StatefulWidget {
  final int postId;

  const CommentsScreen({
    super.key,
    required this.postId,
  });

  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  late final CommentsViewModel _viewModel;
  final Set<int> _likedComments = {};
  final TextEditingController _commentController = TextEditingController();
  ScrollController? _scrollController;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    final authViewModel = context.read<AuthViewModel>();
    _viewModel = CommentsViewModel(
      sl<PostRepository>(),
      authViewModel,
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

  @override
  void dispose() {
    _scrollController?.removeListener(_onScroll);
    _commentController.dispose();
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
              body: SafeArea(
                child: Column(
                  children: [
                    CustomDragHandle(),
                    CustomAppBar(title: ViewConstants.comments),
                    Expanded(
                      child: AnimatedBuilder(
                        animation: _viewModel,
                        builder: (context, child) {
                          if (_viewModel.isLoading &&
                              _viewModel.comments.isEmpty) {
                            return Center(
                              child: CircularProgressIndicator(
                                color: theme.primary,
                              ),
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
    final authors = viewModel.authors;

    return ListView.separated(
      controller: scrollController,
      padding: EdgeInsets.zero,
      itemCount: comments.length + (viewModel.isLoadingMore ? 1 : 0),
      separatorBuilder: (context, index) {
        if (index >= comments.length) return SizedBox.shrink();
        return Divider(
          height: 1,
          thickness: 1,
          color: theme.dividerColor.withAlpha(102),
        );
      },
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

        final comment = comments[index];
        final author = authors[comment.authorId];
        final authorName = author?['name'] as String? ?? 'Unknown';
        final authorPhotoUrl = author?['photo_url'] as String?;

        return _buildCommentItem(
          theme,
          comment,
          authorName,
          authorPhotoUrl,
        );
      },
    );
  }

  Widget _buildCommentItem(
    BaseTheme theme,
    PostComment comment,
    String authorName,
    String? authorPhotoUrl,
  ) {
    final initials = authorName
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0].toUpperCase() : '')
        .take(2)
        .join();

    final timeAgo = comment.createdAt != null
        ? formatTimeAgo(comment.createdAt!)
        : 'Unknown time';

    final commentId = comment.id ?? 0;
    final isLiked = _likedComments.contains(commentId);

    return Padding(
      padding: EdgeInsets.all(AppConstants.gap16Px.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (authorPhotoUrl != null)
            ClipOval(
              child: CachedNetworkImage(
                imageUrl: authorPhotoUrl,
                width: 36.w,
                height: 36.h,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  width: 36.w,
                  height: 36.h,
                  color: theme.dividerColor,
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.primary,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  width: 36.w,
                  height: 36.h,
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
                        fontSize: AppConstants.font12Px.f,
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.dividerColor,
              ),
              alignment: Alignment.center,
              child: Text(
                initials,
                style: TextStyle(
                  color: theme.primaryText,
                  fontWeight: FontWeight.bold,
                  fontSize: AppConstants.font12Px.f,
                ),
              ),
            ),
          SizedBox(width: AppConstants.gap12Px.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      authorName,
                      style: TextStyle(
                        fontSize: AppConstants.font14Px.f,
                        fontWeight: FontWeight.bold,
                        color: theme.primaryText,
                      ),
                    ),
                    SizedBox(width: AppConstants.gap6Px.w),
                    Text(
                      "• $timeAgo",
                      style: TextStyle(
                        fontSize: AppConstants.font12Px.f,
                        color: theme.subText,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppConstants.gap4Px.h),
                Text(
                  comment.content,
                  style: AppFonts.text,
                ),
                SizedBox(height: AppConstants.gap8Px.h),
                Row(
                  children: [
                    TranslatedText(
                      ViewConstants.reply,
                      style: TextStyle(
                        fontSize: AppConstants.font12Px.f,
                        fontWeight: FontWeight.w600,
                        color: theme.subText,
                      ),
                    ),
                    SizedBox(width: AppConstants.gap16Px.w),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isLiked) {
                            _likedComments.remove(commentId);
                          } else {
                            _likedComments.add(commentId);
                          }
                        });
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Row(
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
                                isLiked
                                    ? theme.primary
                                    : theme.subText.withAlpha(150),
                                BlendMode.srcIn,
                              ),
                              child: Image.asset(
                                isLiked
                                    ? AppAssets.pawFilled
                                    : AppAssets.pawOutlined,
                                width: AppConstants.font14Px.w,
                                height: AppConstants.font14Px.h,
                              ),
                            ),
                          ),
                          SizedBox(width: AppConstants.gap6Px.w),
                          Text(
                            "0",
                            style: TextStyle(
                              fontSize: AppConstants.font12Px.f,
                              fontWeight: FontWeight.w500,
                              color: theme.subText.withAlpha(150),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomInput(BuildContext context, BaseTheme theme) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(
          top: BorderSide(
            color: theme.dividerColor,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(
            child: Container(
              height: 56.h,
              padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
              decoration: BoxDecoration(
                color: theme.inputBackground,
                borderRadius: BorderRadius.circular(AppConstants.radiusMax),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      onTapOutside: (event) {
                        FocusScope.of(context).unfocus();
                      },
                      decoration: InputDecoration(
                        hintText: ViewConstants.addCommentPlaceholder.tr(),
                        hintStyle: TextStyle(
                          color: theme.subText.withAlpha(150),
                          fontSize: AppConstants.font14Px.f,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      style: TextStyle(
                        color: theme.primaryText,
                        fontSize: AppConstants.font14Px.f,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: AppConstants.gap12Px.w),
          AnimatedBuilder(
            animation: _viewModel,
            builder: (context, child) {
              return CustomButton(
                text: ViewConstants.postAction,
                onPressed: _viewModel.isCreating || !_hasText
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

  Future<void> _handleComment(BuildContext context) async {
    final content = _commentController.text.trim();
    if (content.isEmpty) return;

    FocusScope.of(context).unfocus();

    final result = await _viewModel.createComment(content: content);

    if (result is DataSuccess && mounted) {
      _commentController.clear();
    }
  }
}
