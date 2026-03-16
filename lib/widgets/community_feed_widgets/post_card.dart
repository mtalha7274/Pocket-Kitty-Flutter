import 'dart:io';
import 'dart:ui' as ui;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../config/theme/fonts.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/utils/community_video_controller_cache.dart';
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
import '../../views/feed/video_viewer_screen.dart';
import '../../views/sheets/post_options_sheet.dart';
import '../../widgets/link_rich_text.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/supabase_image.dart';
import '../../widgets/translated_text.dart';

class PostCard extends StatefulWidget {
  final Post post;
  final CommunityFeedViewModel viewModel;
  final VoidCallback? onCommentTap;
  final VoidCallback? onPostDeleted;
  final String heroTagPrefix;
  final bool isDetailView;
  final Map<int, VideoPlayerController> videoControllers;
  final int? autoplayVideoIndex;
  final bool isAutoplayVideoMuted;
  final VoidCallback? onAutoplayMuteToggle;
  final ValueChanged<int>? onVideoTap;

  const PostCard({
    super.key,
    required this.post,
    required this.viewModel,
    this.onCommentTap,
    this.onPostDeleted,
    this.heroTagPrefix = 'image_',
    this.isDetailView = false,
    this.videoControllers = const {},
    this.autoplayVideoIndex,
    this.isAutoplayVideoMuted = true,
    this.onAutoplayMuteToggle,
    this.onVideoTap,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _isExpanded = false;
  static const int _collapsedPreviewLines = 3;
  final Map<int, VideoPlayerController> _feedVideoControllers = {};
  final Map<int, String> _feedVideoControllerPaths = {};
  int? _feedAutoplayVideoIndex;
  String? _feedVideoSignature;
  int _feedAutoplayRequestId = 0;

  @override
  void initState() {
    super.initState();
    _syncFeedVideoController();
  }

  @override
  void didUpdateWidget(covariant PostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncFeedVideoController();
  }

  @override
  void dispose() {
    _releaseFeedVideoControllers();
    super.dispose();
  }

  Map<int, VideoPlayerController> get _activeVideoControllers =>
      widget.isDetailView ? widget.videoControllers : _feedVideoControllers;

  int? get _activeAutoplayVideoIndex =>
      widget.isDetailView ? widget.autoplayVideoIndex : _feedAutoplayVideoIndex;

  void _syncFeedVideoController() {
    if (widget.isDetailView || widget.post.isUploading) {
      _releaseFeedVideoControllers();
      return;
    }

    final mediaItems = widget.post.mediaUrls ?? const <PostMedia>[];
    MapEntry<int, PostMedia>? firstVideoEntry;
    for (final entry in mediaItems.asMap().entries) {
      if (entry.value.isVideo) {
        firstVideoEntry = entry;
        break;
      }
    }

    final signature = firstVideoEntry == null
        ? ''
        : '${firstVideoEntry.key}:${firstVideoEntry.value.url}';

    if (_feedVideoSignature == signature) return;

    final requestId = ++_feedAutoplayRequestId;
    _prepareFeedAutoplayController(firstVideoEntry, requestId);
  }

  Future<void> _prepareFeedAutoplayController(
    MapEntry<int, PostMedia>? firstVideoEntry,
    int requestId,
  ) async {
    _releaseFeedVideoControllers();

    if (firstVideoEntry == null) {
      if (!mounted || requestId != _feedAutoplayRequestId) return;
      setState(() {
        _feedVideoSignature = '';
        _feedAutoplayVideoIndex = null;
      });
      return;
    }

    final mediaIndex = firstVideoEntry.key;
    final mediaItem = firstVideoEntry.value;

    try {
      final controller = await CommunityVideoControllerCache.instance.acquire(
        bucket: AppConstants.communityStorageBucket,
        storagePath: mediaItem.url,
      );

      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();

      if (!mounted ||
          widget.isDetailView ||
          requestId != _feedAutoplayRequestId) {
        CommunityVideoControllerCache.instance.release(
          bucket: AppConstants.communityStorageBucket,
          storagePath: mediaItem.url,
        );
        return;
      }

      setState(() {
        _feedVideoControllers[mediaIndex] = controller;
        _feedVideoControllerPaths[mediaIndex] = mediaItem.url;
        _feedAutoplayVideoIndex = mediaIndex;
        _feedVideoSignature = '$mediaIndex:${mediaItem.url}';
      });
    } catch (_) {
      if (!mounted || requestId != _feedAutoplayRequestId) return;
      setState(() {
        _feedVideoSignature = '';
        _feedAutoplayVideoIndex = null;
      });
    }
  }

  void _releaseFeedVideoControllers() {
    for (final path in _feedVideoControllerPaths.values) {
      CommunityVideoControllerCache.instance.release(
        bucket: AppConstants.communityStorageBucket,
        storagePath: path,
      );
    }

    _feedVideoControllers.clear();
    _feedVideoControllerPaths.clear();
    _feedAutoplayVideoIndex = null;
    _feedVideoSignature = null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final authorName = widget.post.authorName ?? ViewConstants.unknown.tr();
    final authorPhotoUrl = widget.post.authorPhotoUrl;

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
                          ProfileAvatar(
                            url: authorPhotoUrl,
                            size: 40.d,
                          ),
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
      double singleMediaHeight = imageSize;
      if (firstMedia.width != null &&
          firstMedia.height != null &&
          firstMedia.width! > 0) {
        singleMediaHeight =
            (firstMedia.height! / firstMedia.width!) * screenWidth;
      }
      singleMediaHeight =
          singleMediaHeight.clamp(0.0, maxSingleImageHeight).toDouble();

      return Container(
        width: imageSize,
        height: singleMediaHeight,
        color: theme.surface,
        child: _buildMediaTile(
          context,
          theme,
          mediaItems,
          0,
          imageSize,
          singleMediaHeight,
          placeholderHeight: singleMediaHeight,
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
              child: _buildMediaTile(
                context,
                theme,
                mediaItems,
                0,
                halfSize,
                imageSize,
              ),
            ),
            Container(width: 1.d, color: theme.surface),
            Expanded(
              child: _buildMediaTile(
                context,
                theme,
                mediaItems,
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
                    child: _buildMediaTile(
                      context,
                      theme,
                      mediaItems,
                      0,
                      halfSize,
                      halfSize,
                    ),
                  ),
                  Container(height: 1.d, color: theme.surface),
                  Expanded(
                    child: _buildMediaTile(
                      context,
                      theme,
                      mediaItems,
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
              child: _buildMediaTile(
                context,
                theme,
                mediaItems,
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
                    child: _buildMediaTile(
                      context,
                      theme,
                      mediaItems,
                      0,
                      halfSize,
                      halfSize,
                    ),
                  ),
                  Container(width: 1.d, color: theme.surface),
                  Expanded(
                    child: _buildMediaTile(
                      context,
                      theme,
                      mediaItems,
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
                    child: _buildMediaTile(
                      context,
                      theme,
                      mediaItems,
                      2,
                      halfSize,
                      halfSize,
                    ),
                  ),
                  Container(width: 1.d, color: theme.surface),
                  Expanded(
                    child: _buildMediaTile(
                      context,
                      theme,
                      mediaItems,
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

  Widget _buildMediaTile(BuildContext context, BaseTheme theme,
      List<PostMedia> mediaItems, int index, double width, double? height,
      {double? placeholderHeight}) {
    final mediaItem = mediaItems[index];
    final shouldRenderInlineVideo = mediaItem.isVideo &&
        (_activeAutoplayVideoIndex == index || widget.isDetailView);
    final mediaContent = mediaItem.isVideo
        ? (shouldRenderInlineVideo
            ? _buildInlineVideo(
                theme,
                index,
                width,
                height ?? placeholderHeight,
              )
            : _buildVideoThumbnail(
                theme,
                mediaItem,
                width,
                height ?? placeholderHeight,
              ))
        : _buildImageTile(
            theme,
            mediaItem,
            width,
            height,
            placeholderHeight,
          );

    return GestureDetector(
      onTap: () {
        _handleMediaTap(context, mediaItems, index);
      },
      child: mediaContent,
    );
  }

  Future<void> _handleMediaTap(
    BuildContext context,
    List<PostMedia> mediaItems,
    int index,
  ) async {
    final mediaItem = mediaItems[index];

    if (!widget.isDetailView && mediaItem.isVideo) {
      await _openFeedVideoViewer(context, mediaItem, index);
      return;
    }

    if (mediaItem.isVideo) {
      widget.onVideoTap?.call(index);
      return;
    }

    final imageMediaItems = mediaItems.where((media) => media.isImage).toList();
    final imageIndex =
        mediaItems.take(index).where((media) => media.isImage).length;

    AppRouter.push(
      context,
      ImageViewerScreen(
        imageReferences: imageMediaItems.map((media) => media.url).toList(),
        initialIndex: imageIndex,
        heroTagPrefix: widget.heroTagPrefix,
      ),
      transition: RouteTransition.fade,
    );
  }

  Future<void> _openFeedVideoViewer(
    BuildContext context,
    PostMedia mediaItem,
    int index,
  ) async {
    var controller = _feedVideoControllers[index];
    var shouldReleaseController = false;
    var isLoadingDialogVisible = false;
    final rootNavigator = Navigator.of(context, rootNavigator: true);

    if (controller == null) {
      isLoadingDialogVisible = true;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (dialogContext) => const Material(
          color: Colors.black,
          child: Center(
            child: Icon(
              Icons.play_circle_outline,
              color: Colors.white,
              size: 56,
            ),
          ),
        ),
      );

      try {
        controller = await CommunityVideoControllerCache.instance.acquire(
          bucket: AppConstants.communityStorageBucket,
          storagePath: mediaItem.url,
        );
        shouldReleaseController = true;
      } catch (_) {
        if (isLoadingDialogVisible) {
          rootNavigator.pop();
          isLoadingDialogVisible = false;
        }
        return;
      } finally {
        if (isLoadingDialogVisible && rootNavigator.canPop()) {
          rootNavigator.pop();
          isLoadingDialogVisible = false;
        }
      }
    }

    await controller.pause();
    await controller.play();

    if (!context.mounted) {
      if (shouldReleaseController) {
        CommunityVideoControllerCache.instance.release(
          bucket: AppConstants.communityStorageBucket,
          storagePath: mediaItem.url,
        );
      }
      return;
    }

    await AppRouter.push(
      context,
      VideoViewerScreen(controller: controller),
      transition: RouteTransition.fade,
    );

    if (index == _feedAutoplayVideoIndex) {
      await controller.setVolume(0);
      await controller.setLooping(true);
      await controller.play();
    }

    if (shouldReleaseController) {
      CommunityVideoControllerCache.instance.release(
        bucket: AppConstants.communityStorageBucket,
        storagePath: mediaItem.url,
      );
    }
  }

  Widget _buildImageTile(
    BaseTheme theme,
    PostMedia mediaItem,
    double width,
    double? height,
    double? placeholderHeight,
  ) {
    final imageReference = mediaItem.url;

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

    final heroTag = '${widget.heroTagPrefix}$imageReference';
    return Hero(
      tag: heroTag,
      child: image,
    );
  }

  Widget _buildVideoThumbnail(
    BaseTheme theme,
    PostMedia mediaItem,
    double width,
    double? height,
  ) {
    final thumbnailReference = mediaItem.thumbnailUrl;
    final placeholder = _buildVideoPlaceholder(width, height);

    final thumbnail = widget.post.isUploading
        ? (thumbnailReference != null
            ? Image.file(
                File(thumbnailReference),
                fit: BoxFit.cover,
                width: width,
                height: height,
                errorBuilder: (context, error, stackTrace) => placeholder,
              )
            : placeholder)
        : (thumbnailReference != null
            ? SupabaseImage(
                key: Key(thumbnailReference),
                imageReference: thumbnailReference,
                bucket: AppConstants.communityStorageBucket,
                fit: BoxFit.cover,
                width: width,
                height: height,
                placeholder: placeholder,
                errorWidget: placeholder,
              )
            : placeholder);

    return Stack(
      fit: StackFit.expand,
      children: [
        thumbnail,
        Center(
          child: Icon(
            Icons.play_circle_outline,
            color: Colors.white,
            size: 44.d,
          ),
        ),
      ],
    );
  }

  Widget _buildInlineVideo(
    BaseTheme theme,
    int index,
    double width,
    double? height,
  ) {
    final controller = _activeVideoControllers[index];
    if (controller == null) {
      return _buildVideoPlaceholder(width, height);
    }

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        return Stack(
          fit: StackFit.expand,
          children: [
            if (!value.isInitialized)
              _buildVideoPlaceholder(width, height)
            else
              ClipRect(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: value.size.width <= 0 ? width : value.size.width,
                    height: value.size.height <= 0
                        ? (height ?? width)
                        : value.size.height,
                    child: VideoPlayer(controller),
                  ),
                ),
              ),
            if (value.isInitialized && !value.isPlaying)
              IgnorePointer(
                child: Center(
                  child: Icon(
                    Icons.play_circle_outline,
                    color: Colors.white,
                    size: 52.d,
                  ),
                ),
              ),
            if (widget.isDetailView &&
                widget.autoplayVideoIndex == index &&
                value.isInitialized &&
                widget.onAutoplayMuteToggle != null)
              Positioned(
                right: AppConstants.gap12Px.w,
                bottom: AppConstants.gap12Px.h,
                child: GestureDetector(
                  onTap: widget.onAutoplayMuteToggle,
                  child: Container(
                    padding: EdgeInsets.all(AppConstants.gap8Px.w),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(128),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      widget.isAutoplayVideoMuted
                          ? Icons.volume_off_outlined
                          : Icons.volume_up_outlined,
                      color: Colors.white,
                      size: 20.d,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildVideoPlaceholder(double width, double? height) {
    return Container(
      width: width,
      height: height,
      color: Colors.black,
      child: Center(
        child: Icon(
          Icons.play_circle_outline,
          color: Colors.white,
          size: 44.d,
        ),
      ),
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
