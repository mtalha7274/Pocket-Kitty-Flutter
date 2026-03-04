import 'dart:io';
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
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/time_utils.dart';
import '../../models/post_models.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../views/community/image_viewer_screen.dart';
import '../../views/community/post_detail_screen.dart';
import '../../views/community/user_profile_screen.dart';
import '../../views/sheets/post_options_sheet.dart';
import '../../widgets/link_rich_text.dart';
import '../../widgets/supabase_image.dart';
import '../../widgets/translated_text.dart';

class PostCard extends StatefulWidget {
  final Post post;
  final CommunityFeedViewModel viewModel;
  final VoidCallback? onCommentTap;
  final VoidCallback? onPostDeleted;

  const PostCard({
    super.key,
    required this.post,
    required this.viewModel,
    this.onCommentTap,
    this.onPostDeleted,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _isExpanded = false;
  static const int _collapsedPreviewLines = 3;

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

    final mediaItems = widget.post.mediaUrls ?? [];
    final postTitle = widget.post.title?.trim();
    final hasTitle = postTitle != null && postTitle.isNotEmpty;
    final hasContent = widget.post.content.isNotEmpty;
    final hasTextSection = hasTitle || hasContent;

    final isUploading = widget.post.isUploading;

    final card = IgnorePointer(
      ignoring: isUploading,
      child: Opacity(
        opacity: isUploading ? 0.5 : 1.0,
        child: Container(
          color: theme.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                    GestureDetector(
                      onTap: () => AppRouter.push(
                        context,
                        UserProfileScreen(
                          id: widget.post.authorId,
                          name: authorName,
                          photoUrl: authorPhotoUrl,
                        ),
                      ),
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          if (authorPhotoUrl != null)
                            ClipOval(
                              child: CachedNetworkImage(
                                imageUrl: authorPhotoUrl,
                                width: 40.d,
                                height: 40.d,
                                fit: BoxFit.cover,
                                filterQuality: FilterQuality.none,
                                placeholder: (context, url) => Container(
                                  width: 40.d,
                                  height: 40.d,
                                  color: theme.dividerColor,
                                ),
                                errorWidget: (context, url, error) =>
                                    _noImagePlaceholder(theme, initials),
                              ),
                            )
                          else
                            _noImagePlaceholder(theme, initials),
                          SizedBox(width: AppConstants.gap12Px.w),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                authorName,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: theme.themeData.textTheme.titleSmall
                                    ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.primaryText,
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    "$timeAgo • ",
                                    style: theme.themeData.textTheme.bodySmall
                                        ?.copyWith(
                                      color: theme.subText,
                                      fontSize: AppConstants.font12Px.f,
                                    ),
                                  ),
                                  TranslatedText(
                                    widget.post.topic.localizedString,
                                    style: theme.themeData.textTheme.bodySmall
                                        ?.copyWith(
                                      color: widget.post.topic.color,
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
                    ),
                    if (_isOwnPost(context))
                      GestureDetector(
                        onTap: () => _showDeleteSheet(context),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: AppConstants.gap8Px.w),
                          child: Icon(
                            Icons.more_horiz,
                            color: theme.subText,
                            size: 20.d,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (hasTextSection)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppConstants.gap16Px.w,
                  ),
                  child: _buildExpandableText(
                    context,
                    theme,
                    postTitle: postTitle,
                  ),
                ),
              if (mediaItems.isNotEmpty) ...[
                if (hasTextSection) SizedBox(height: AppConstants.gap12Px.h),
                _buildImageGrid(context, theme, mediaItems),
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
        ),
      ),
    );

    return card;
  }

  Container _noImagePlaceholder(BaseTheme theme, String initials) {
    return Container(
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
    });
  }

  Widget _buildExpandableText(
    BuildContext context,
    BaseTheme theme, {
    String? postTitle,
  }) {
    final title = postTitle?.trim() ?? '';
    final content = widget.post.content;
    final hasTitle = title.isNotEmpty;
    final hasContent = content.isNotEmpty;

    if (!hasTitle && !hasContent) {
      return const SizedBox.shrink();
    }

    final contentWidth =
        MediaQuery.sizeOf(context).width - (AppConstants.gap16Px.w * 2);

    final titleStyle = TextStyle(
      fontSize: AppConstants.font18Px.f,
      fontWeight: FontWeight.w700,
      color: theme.primaryText,
      height: 1.3,
    );

    final titleMetrics = hasTitle
        ? _measureTextLayout(
            text: title,
            style: titleStyle,
            maxWidth: contentWidth,
            maxLines: _collapsedPreviewLines,
          )
        : const _TextLayoutMetrics.empty();

    final titleVisibleLines = hasTitle
        ? titleMetrics.lineCount.clamp(0, _collapsedPreviewLines).toInt()
        : 0;

    final remainingContentLines = (_collapsedPreviewLines - titleVisibleLines)
        .clamp(
          0,
          _collapsedPreviewLines,
        )
        .toInt();

    final contentMetrics = hasContent && remainingContentLines > 0
        ? _measureTextLayout(
            text: content,
            style: AppFonts.text,
            maxWidth: contentWidth,
            maxLines: remainingContentLines,
          )
        : const _TextLayoutMetrics.empty();

    final titleOverflows = hasTitle && titleMetrics.didExceedMaxLines;
    final contentOverflows = hasContent &&
        (remainingContentLines == 0 || contentMetrics.didExceedMaxLines);

    final shouldShowToggle = titleOverflows || contentOverflows;
    final isExpanded = _isExpanded && shouldShowToggle;
    final showCollapsedContent = hasContent && remainingContentLines > 0;

    final collapsedTextSection = Column(
      key: const ValueKey<String>('collapsed_text_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasTitle)
          Text(
            title,
            maxLines: _collapsedPreviewLines,
            overflow: TextOverflow.clip,
            style: titleStyle,
          ),
        if (showCollapsedContent) ...[
          if (hasTitle) SizedBox(height: AppConstants.gap6Px.h),
          LinkRichText(
            text: content,
            style: AppFonts.text,
            theme: theme,
            maxLines: remainingContentLines,
          ),
        ],
      ],
    );

    final expandedTextSection = Column(
      key: const ValueKey<String>('expanded_text_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasTitle)
          Text(
            title,
            style: titleStyle,
          ),
        if (hasContent) ...[
          if (hasTitle) SizedBox(height: AppConstants.gap6Px.h),
          LinkRichText(
            text: content,
            style: AppFonts.text,
            theme: theme,
          ),
        ],
      ],
    );

    return SizedBox(
      width: contentWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (shouldShowToggle)
            GestureDetector(
              onTap: _toggleExpansion,
              behavior: HitTestBehavior.opaque,
              child: AnimatedCrossFade(
                firstChild: collapsedTextSection,
                secondChild: expandedTextSection,
                crossFadeState: isExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 300),
                firstCurve: Curves.easeInOut,
                secondCurve: Curves.easeInOut,
                sizeCurve: Curves.easeInOut,
                alignment: Alignment.topLeft,
              ),
            )
          else
            collapsedTextSection,
          if (shouldShowToggle)
            GestureDetector(
              onTap: _toggleExpansion,
              child: Padding(
                padding: EdgeInsets.only(top: AppConstants.gap4Px.h),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      axis: Axis.horizontal,
                      child: child,
                    ),
                  ),
                  child: TranslatedText(
                    isExpanded ? ViewConstants.seeLess : ViewConstants.seeMore,
                    key: ValueKey<bool>(isExpanded),
                    style: AppFonts.text.copyWith(
                      color: theme.primaryText,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  _TextLayoutMetrics _measureTextLayout({
    required String text,
    required TextStyle style,
    required double maxWidth,
    required int maxLines,
  }) {
    if (text.isEmpty) {
      return const _TextLayoutMetrics.empty();
    }

    if (maxLines <= 0) {
      return const _TextLayoutMetrics(
        lineCount: 0,
        didExceedMaxLines: true,
      );
    }

    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: maxLines,
      textDirection: ui.TextDirection.ltr,
    );
    painter.layout(maxWidth: maxWidth);

    return _TextLayoutMetrics(
      lineCount: painter.computeLineMetrics().length,
      didExceedMaxLines: painter.didExceedMaxLines,
    );
  }

  void _showDeleteSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => PostOptionsSheet(
        onDelete: () async {
          if (widget.post.id != null) {
            final deleted = await widget.viewModel.deletePost(widget.post.id!);
            if (deleted) {
              widget.onPostDeleted?.call();
            }
          }
        },
      ),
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
      onTap: () async {
        if (widget.onCommentTap != null) {
          widget.onCommentTap!();
          return;
        }
        final postId = widget.post.id;
        if (postId == null) return;

        await AppRouter.push(
          context,
          PostDetailScreen(
            postId: postId,
            notificationType: NotificationType.system,
            initialPost: widget.post,
          ),
          transition: RouteTransition.bottomUp,
        );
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

  Widget _buildImageGrid(
      BuildContext context, BaseTheme theme, List<PostMedia> mediaItems) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final imageSize = screenWidth;
    final halfSize = (screenWidth - 1.d) / 2;
    final maxSingleImageHeight = screenHeight * 0.8;

    if (mediaItems.length == 1) {
      final firstMedia = mediaItems[0];
      double? singleImageHeight;
      if (firstMedia.width != null &&
          firstMedia.height != null &&
          firstMedia.width! > 0) {
        singleImageHeight =
            (firstMedia.height! / firstMedia.width!) * screenWidth;
      }

      return Container(
        width: imageSize,
        constraints: BoxConstraints(maxHeight: maxSingleImageHeight),
        color: theme.surface,
        child: _buildTappableImage(
          context,
          theme,
          firstMedia.url,
          0,
          halfSize,
          null,
          placeholderHeight: singleImageHeight ?? imageSize,
        ),
      );
    }

    if (mediaItems.length == 2) {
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
                mediaItems[0].url,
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
                mediaItems[1].url,
                1,
                halfSize,
                imageSize,
              ),
            ),
          ],
        ),
      );
    }

    if (mediaItems.length == 3) {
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
                      mediaItems[0].url,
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
                      mediaItems[1].url,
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
                mediaItems[2].url,
                2,
                halfSize,
                imageSize,
              ),
            ),
          ],
        ),
      );
    }

    if (mediaItems.length == 4) {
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
                      mediaItems[0].url,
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
                      mediaItems[1].url,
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
                      mediaItems[2].url,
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
                      mediaItems[3].url,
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

  Widget _buildTappableImage(BuildContext context, BaseTheme theme,
      String imageReference, int index, double width, double? height,
      {double? placeholderHeight}) {
    if (widget.post.isUploading) {
      return Image.file(
        File(imageReference),
        fit: BoxFit.cover,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) => Container(
          width: width,
          height: height ?? placeholderHeight,
          color: theme.dividerColor,
        ),
      );
    }

    final image = SupabaseImage(
      key: Key(imageReference),
      imageReference: imageReference,
      bucket: AppConstants.communityStorageBucket,
      fit: BoxFit.cover,
      width: width,
      height: height,
      placeholder: Container(
        width: width,
        height: height ?? placeholderHeight,
        color: theme.dividerColor,
      ),
    );

    final imageChild = Hero(
      tag: 'image_$imageReference',
      child: image,
    );

    return GestureDetector(
      onTap: () {
        final allUrls =
            (widget.post.mediaUrls ?? []).map((m) => m.url).toList();
        if (allUrls.isEmpty) allUrls.add(imageReference);
        AppRouter.push(
          context,
          ImageViewerScreen(
            imageReferences: allUrls,
            initialIndex: index,
          ),
          transition: RouteTransition.fade,
        );
      },
      child: imageChild,
    );
  }
}

class _TextLayoutMetrics {
  final int lineCount;
  final bool didExceedMaxLines;

  const _TextLayoutMetrics({
    required this.lineCount,
    required this.didExceedMaxLines,
  });

  const _TextLayoutMetrics.empty()
      : lineCount = 0,
        didExceedMaxLines = false;
}
