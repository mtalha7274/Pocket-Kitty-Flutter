import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../config/theme/fonts.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/community_view_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/utils/time_utils.dart';
import '../../core/utils/ui.dart';
import '../../models/post_models.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/popups/native_popup.dart';
import '../../widgets/supabase_image.dart';
import '../../widgets/translated_text.dart';
import '../../../views/community/comments_screen.dart';
import '../../../views/community/image_viewer_screen.dart';

class PostCard extends StatefulWidget {
  final Post post;
  final CommunityFeedViewModel viewModel;

  const PostCard({
    super.key,
    required this.post,
    required this.viewModel,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _animationController;
  late Animation<double> _sizeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _sizeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final authorName = widget.post.authorName ?? ViewConstants.unknown.tr();
    final authorPhotoUrl = widget.post.authorPhotoUrl;

    final initials = authorName
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0].toUpperCase() : '')
        .take(2)
        .join();

    final timeAgo = widget.post.createdAt != null
        ? formatTimeAgo(widget.post.createdAt!)
        : ViewConstants.unknownTime.tr();

    final topicColor = _getTopicColor(widget.post.topic);
    final topicKey = _getTopicTranslationKey(widget.post.topic);

    final imageReferences = widget.post.mediaUrls ?? [];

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
                if (_isOwnPost(context)) _buildMoreMenu(context, theme),
              ],
            ),
          ),
          if (widget.post.content.isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
              child: _buildExpandableText(context, theme),
            ),
          if (imageReferences.isNotEmpty) ...[
            if (widget.post.content.isNotEmpty)
              SizedBox(height: AppConstants.gap12Px.h),
            _buildImageGrid(context, theme, imageReferences),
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
                    _buildLikeButton(context, theme),
                    _buildCommentButton(context, theme),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isOwnPost(BuildContext context) {
    final authViewModel = context.read<AuthViewModel>();
    final currentUser = authViewModel.appUser;
    return currentUser?.id != null && widget.post.authorId == currentUser!.id;
  }

  void _toggleExpansion() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  Widget _buildExpandableText(BuildContext context, BaseTheme theme) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (widget.post.content.isEmpty) {
          return const SizedBox.shrink();
        }

        final textPainter = TextPainter(
          text: TextSpan(
            text: widget.post.content,
            style: AppFonts.text,
          ),
          maxLines: 3,
          textDirection: ui.TextDirection.ltr,
        );
        textPainter.layout(maxWidth: constraints.maxWidth);
        final shouldShowSeeMore = textPainter.didExceedMaxLines;

        if (!shouldShowSeeMore) {
          return Text(
            widget.post.content,
            style: AppFonts.text,
          );
        }

        int start = 0;
        int end = widget.post.content.length;
        int bestFit = 0;

        while (start <= end) {
          final mid = (start + end) ~/ 2;
          final testText = widget.post.content.substring(0, mid);
          final testPainter = TextPainter(
            text: TextSpan(
              text: testText,
              style: AppFonts.text,
            ),
            maxLines: 3,
            textDirection: ui.TextDirection.ltr,
          );
          testPainter.layout(maxWidth: constraints.maxWidth);

          if (!testPainter.didExceedMaxLines) {
            bestFit = mid;
            start = mid + 1;
          } else {
            end = mid - 1;
          }
        }

        while (bestFit > 0 &&
            bestFit < widget.post.content.length &&
            widget.post.content[bestFit - 1] != ' ' &&
            widget.post.content[bestFit - 1] != '\n') {
          bestFit--;
        }

        if (bestFit == 0) {
          bestFit = widget.post.content.length;
        }

        final visibleText = widget.post.content.substring(0, bestFit).trim();
        final hiddenText = widget.post.content.substring(bestFit).trim();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: _toggleExpansion,
              behavior: HitTestBehavior.opaque,
              child: Text(
                visibleText,
                style: AppFonts.text,
                maxLines: 3,
              ),
            ),
            ClipRect(
              child: SizeTransition(
                sizeFactor: _sizeAnimation,
                axisAlignment: -1.0,
                child: FadeTransition(
                  opacity: _sizeAnimation,
                  child: Padding(
                    padding: EdgeInsets.only(top: AppConstants.gap4Px.h),
                    child: GestureDetector(
                      onTap: _toggleExpansion,
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        width: constraints.maxWidth,
                        child: Text(
                          hiddenText.trim(),
                          style: AppFonts.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: _toggleExpansion,
              child: Padding(
                padding: EdgeInsets.only(top: AppConstants.gap4Px.h),
                child: TranslatedText(
                  _isExpanded ? ViewConstants.seeLess : ViewConstants.seeMore,
                  style: AppFonts.text.copyWith(
                    color: theme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMoreMenu(BuildContext context, BaseTheme theme) {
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
          _showDeleteDialog(context);
        }
      },
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showNativePopup(
      context,
      title: ViewConstants.deletePost,
      description: ViewConstants.deletePostDescription,
      secondaryActionTitle: ViewConstants.cancel,
      primaryActionTitle: ViewConstants.delete,
      secondaryAction: () {},
      primaryAction: () async {
        if (widget.post.id != null) {
          final success = await widget.viewModel.deletePost(widget.post.id!);
          if (success && context.mounted) {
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

  Widget _buildLikeButton(BuildContext context, BaseTheme theme) {
    final isLiked = widget.post.isLikedByMe;
    final likesCount = widget.post.likesCount;

    return GestureDetector(
      onTap: () {
        if (widget.post.id != null) {
          widget.viewModel.toggleLike(widget.post.id!);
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

  Widget _buildCommentButton(BuildContext context, BaseTheme theme) {
    return GestureDetector(
      onTap: () {
        if (widget.post.id != null) {
          showModalSheet(
            context: context,
            isScrollControlled: true,
            content: CommentsScreen(postId: widget.post.id!),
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
              widget.post.commentsCount.toString(),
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

  Widget _buildImageGrid(
      BuildContext context, BaseTheme theme, List<String> imageReferences) {
    final screenWidth = MediaQuery.of(context).size.width;
    final imageSize = screenWidth;
    final halfSize = (screenWidth - 1.d) / 2;

    if (imageReferences.length == 1) {
      return Container(
        width: imageSize,
        height: imageSize,
        color: theme.surface,
        child: _buildTappableImage(
          context,
          theme,
          imageReferences[0],
          0,
          imageSize,
          imageSize,
        ),
      );
    }

    if (imageReferences.length == 2) {
      return Container(
        width: imageSize,
        height: imageSize,
        color: theme.surface,
        child: Row(
          children: [
            Expanded(
              child: _buildTappableImage(
                context,
                theme,
                imageReferences[0],
                0,
                halfSize,
                imageSize,
              ),
            ),
            Container(width: 1.d, color: theme.surface),
            Expanded(
              child: _buildTappableImage(
                context,
                theme,
                imageReferences[1],
                1,
                halfSize,
                imageSize,
              ),
            ),
          ],
        ),
      );
    }

    if (imageReferences.length == 3) {
      return Container(
        width: imageSize,
        height: imageSize,
        color: theme.surface,
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: _buildTappableImage(
                      context,
                      theme,
                      imageReferences[0],
                      0,
                      halfSize,
                      halfSize,
                    ),
                  ),
                  Container(height: 1.d, color: theme.surface),
                  Expanded(
                    child: _buildTappableImage(
                      context,
                      theme,
                      imageReferences[1],
                      1,
                      halfSize,
                      halfSize,
                    ),
                  ),
                ],
              ),
            ),
            Container(width: 1.d, color: theme.surface),
            Expanded(
              child: _buildTappableImage(
                context,
                theme,
                imageReferences[2],
                2,
                halfSize,
                imageSize,
              ),
            ),
          ],
        ),
      );
    }

    if (imageReferences.length == 4) {
      return Container(
        width: imageSize,
        height: imageSize,
        color: theme.surface,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _buildTappableImage(
                      context,
                      theme,
                      imageReferences[0],
                      0,
                      halfSize,
                      halfSize,
                    ),
                  ),
                  Container(width: 1.d, color: theme.surface),
                  Expanded(
                    child: _buildTappableImage(
                      context,
                      theme,
                      imageReferences[1],
                      1,
                      halfSize,
                      halfSize,
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1.d, color: theme.surface),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _buildTappableImage(
                      context,
                      theme,
                      imageReferences[2],
                      2,
                      halfSize,
                      halfSize,
                    ),
                  ),
                  Container(width: 1.d, color: theme.surface),
                  Expanded(
                    child: _buildTappableImage(
                      context,
                      theme,
                      imageReferences[3],
                      3,
                      halfSize,
                      halfSize,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildTappableImage(
    BuildContext context,
    BaseTheme theme,
    String imageReference,
    int index,
    double width,
    double height,
  ) {
    return GestureDetector(
      onTap: () {
        AppRouter.push(
          context,
          ImageViewerScreen(imageReference: imageReference),
        );
      },
      child: SupabaseImage(
        imageReference: imageReference,
        bucket: AppConstants.communityStorageBucket,
        fit: BoxFit.cover,
        width: width,
        height: height,
        placeholder: Container(
          width: width,
          height: height,
          color: theme.dividerColor,
          child: Center(
            child: CircularProgressIndicator(
              color: theme.primary,
            ),
          ),
        ),
        errorWidget: Container(
          width: width,
          height: height,
          color: theme.dividerColor,
          child: Center(
            child: Icon(Icons.broken_image, color: theme.subText),
          ),
        ),
      ),
    );
  }
}
