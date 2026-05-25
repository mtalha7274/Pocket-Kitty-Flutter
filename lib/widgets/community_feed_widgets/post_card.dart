import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:video_player/video_player.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../config/theme/fonts.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/resources/data_state.dart';
import '../../core/utils/community_video_controller_cache.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/ui_utils.dart';
import '../../models/post_models.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/community_feed_view_model.dart';
import '../../viewmodels/feed_video_controller.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../views/community/image_viewer_screen.dart';
import '../../views/community/post_detail_screen.dart';
import '../../views/community/report_content_screen.dart';
import '../../views/community/select_topic_screen.dart';
import '../../views/community/user_profile_screen.dart';
import '../../views/feed/video_viewer_screen.dart';
import '../../views/sheets/post_options_sheet.dart';
import '../../widgets/link_rich_text.dart';
import '../popups/native_popup.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/s3_cached_image.dart';
import '../../widgets/translated_text.dart';
import '../../widgets/user_tier_badge.dart';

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
  bool _isFeedAutoplayVideoMuted = true;
  late final FeedVideoController _feedVideoCoordinator;
  final Map<int, VideoPlayerController> _feedVideoControllers = {};
  final Map<int, PostMedia> _feedVideoControllerPaths = {};
  final Map<int, Future<VideoPlayerController>> _feedVideoLoadFutures = {};
  String? _registeredFeedPostId;
  String? _feedVideoSignature;
  int _feedVideoRequestId = 0;
  int? _loadingFeedVideoIndex;

  @override
  void initState() {
    super.initState();
    _feedVideoCoordinator = context.read<FeedVideoController>();
    _syncFeedVideoController();
  }

  @override
  void didUpdateWidget(covariant PostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isDetailView && oldWidget.post.id != widget.post.id) {
      _isFeedAutoplayVideoMuted = true;
    }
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

  bool get _isActiveAutoplayVideoMuted => widget.isDetailView
      ? widget.isAutoplayVideoMuted
      : _isFeedAutoplayVideoMuted;

  VoidCallback? get _onAutoplayMuteToggle => widget.isDetailView
      ? widget.onAutoplayMuteToggle
      : _toggleFeedAutoplayMute;

  CommunityVideoControllerCache get _videoCache =>
      CommunityVideoControllerCache.instance;

  List<MapEntry<int, PostMedia>> get _feedVideoEntries => widget.isDetailView
      ? const []
      : _videoCache.videoEntries(_feedMediaItems);

  List<PostMedia> get _feedMediaItems =>
      widget.post.mediaUrls ?? const <PostMedia>[];

  MapEntry<int, PostMedia>? get _feedAutoplayVideoEntry {
    if (widget.isDetailView ||
        widget.post.isUploading ||
        widget.post.id == null) {
      return null;
    }

    if (_feedMediaItems.isEmpty) {
      return null;
    }

    return _videoCache.firstVideoEntry(_feedMediaItems);
  }

  int? get _feedAutoplayVideoIndex => _feedAutoplayVideoEntry?.key;

  void _syncFeedVideoController() {
    final autoplayVideoEntry = _feedAutoplayVideoEntry;
    final videoEntries = _feedVideoEntries;
    if (autoplayVideoEntry == null || videoEntries.isEmpty) {
      _releaseFeedVideoControllers();
      return;
    }

    final postId = widget.post.id!.toString();
    final signature = _buildFeedVideoSignature(postId, videoEntries);

    if (_feedVideoSignature == signature) return;

    final requestId = ++_feedVideoRequestId;
    _prepareFeedVideoControllers(
      postId: postId,
      videoEntries: videoEntries,
      autoplayVideoEntry: autoplayVideoEntry,
      requestId: requestId,
      signature: signature,
    );
  }

  String _buildFeedVideoSignature(
    String postId,
    List<MapEntry<int, PostMedia>> videoEntries,
  ) {
    final videoSignature = videoEntries
        .map(
          (entry) =>
              '${entry.key}:${entry.value.type}:${entry.value.storage ?? ''}:${entry.value.url}',
        )
        .join('|');
    return '$postId:$videoSignature';
  }

  bool _isFeedVideoRequestActive({
    required String postId,
    required String signature,
    required int requestId,
  }) {
    if (!mounted ||
        widget.post.id?.toString() != postId ||
        requestId != _feedVideoRequestId) {
      return false;
    }

    final currentEntry = _feedAutoplayVideoEntry;
    final currentVideoEntries = _feedVideoEntries;
    if (currentEntry == null || currentVideoEntries.isEmpty) {
      return false;
    }

    return _buildFeedVideoSignature(postId, currentVideoEntries) == signature;
  }

  Future<void> _prepareFeedVideoControllers({
    required String postId,
    required List<MapEntry<int, PostMedia>> videoEntries,
    required MapEntry<int, PostMedia> autoplayVideoEntry,
    required int requestId,
    required String signature,
  }) async {
    _releaseFeedVideoControllers();

    try {
      await _ensureFeedVideoController(
        bucket: AppConstants.communityStorageBucket,
        postId: postId,
        entry: autoplayVideoEntry,
        signature: signature,
        requestId: requestId,
        isAutoplay: true,
      );

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isFeedVideoRequestActive(
          postId: postId,
          signature: signature,
          requestId: requestId,
        )) {
          return;
        }

        unawaited(
          _preloadRemainingFeedVideoControllers(
            postId: postId,
            videoEntries: videoEntries,
            autoplayVideoIndex: autoplayVideoEntry.key,
            requestId: requestId,
            signature: signature,
          ),
        );
      });
    } catch (_) {
      if (!mounted || requestId != _feedVideoRequestId) return;
      setState(() {
        _feedVideoSignature = null;
      });
    }
  }

  Future<VideoPlayerController> _ensureFeedVideoController({
    required String bucket,
    required String postId,
    required MapEntry<int, PostMedia> entry,
    required String signature,
    required int requestId,
    required bool isAutoplay,
  }) {
    final existingController = _feedVideoControllers[entry.key];
    if (existingController != null) {
      return Future.value(existingController);
    }

    final pendingController = _feedVideoLoadFutures[entry.key];
    if (pendingController != null) {
      return pendingController;
    }

    final future = _videoCache
        .acquireConfigured(
      bucket: bucket,
      mediaItem: entry.value,
      looping: isAutoplay,
      volume: isAutoplay ? 0 : 1,
    )
        .then((controller) {
      if (!_isFeedVideoRequestActive(
        postId: postId,
        signature: signature,
        requestId: requestId,
      )) {
        _videoCache.release(
          bucket: bucket,
          mediaItem: entry.value,
        );
        throw StateError('Stale feed video request.');
      }

      if (_feedVideoControllers[entry.key] != controller ||
          _feedVideoControllerPaths[entry.key]?.url != entry.value.url ||
          _feedVideoControllerPaths[entry.key]?.storage !=
              entry.value.storage ||
          _feedVideoSignature != signature ||
          (isAutoplay && _registeredFeedPostId != postId)) {
        setState(() {
          _feedVideoControllers[entry.key] = controller;
          _feedVideoControllerPaths[entry.key] = entry.value;
          _feedVideoSignature = signature;
          if (isAutoplay) {
            _registeredFeedPostId = postId;
          }
        });
      }

      if (isAutoplay) {
        _feedVideoCoordinator.registerController(postId, controller);
        unawaited(
          _feedVideoCoordinator.setMuted(postId, _isFeedAutoplayVideoMuted),
        );
      }

      return controller;
    }).whenComplete(() {
      _feedVideoLoadFutures.remove(entry.key);
    });

    _feedVideoLoadFutures[entry.key] = future;
    return future;
  }

  Future<void> _preloadRemainingFeedVideoControllers({
    required String postId,
    required List<MapEntry<int, PostMedia>> videoEntries,
    required int autoplayVideoIndex,
    required int requestId,
    required String signature,
  }) async {
    for (final entry in videoEntries) {
      if (entry.key == autoplayVideoIndex) continue;

      try {
        await _ensureFeedVideoController(
          bucket: AppConstants.communityStorageBucket,
          postId: postId,
          entry: entry,
          signature: signature,
          requestId: requestId,
          isAutoplay: false,
        );
      } catch (_) {
        continue;
      }
    }
  }

  void _releaseFeedVideoControllers() {
    final registeredPostId = _registeredFeedPostId;
    if (registeredPostId != null) {
      _feedVideoCoordinator.unregisterController(registeredPostId);
    }

    _videoCache.releaseAll(
      bucket: AppConstants.communityStorageBucket,
      mediaItems: _feedVideoControllerPaths.values,
    );

    _feedVideoControllers.clear();
    _feedVideoControllerPaths.clear();
    _feedVideoLoadFutures.clear();
    _registeredFeedPostId = null;
    _feedVideoSignature = null;
  }

  Future<void> _toggleFeedAutoplayMute() async {
    final autoplayIndex = _feedAutoplayVideoIndex;
    final postId = widget.post.id?.toString();
    if (autoplayIndex == null || postId == null) return;

    final controller = _feedVideoControllers[autoplayIndex];
    if (controller == null) return;

    final isMuted = !_isFeedAutoplayVideoMuted;
    await _feedVideoCoordinator.setMuted(postId, isMuted);

    if (!mounted) return;
    setState(() {
      _isFeedAutoplayVideoMuted = isMuted;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final authorName = widget.post.authorName ?? ViewConstants.unknown.tr();
    final authorPhotoUrl = widget.post.authorPhotoUrl;

    final compactTime = widget.post.createdAt != null
        ? _formatCompactTimeAgo(widget.post.createdAt!)
        : ViewConstants.unknownTime.tr();

    final mediaItems = widget.post.mediaUrls ?? [];
    final postTitle = widget.post.title?.trim();
    final hasTitle = postTitle != null && postTitle.isNotEmpty;
    final hasContent = widget.post.content.isNotEmpty;
    final hasTextSection = hasTitle || hasContent;
    final topicName = widget.post.topicName?.trim();
    final hasTopic = topicName != null && topicName.isNotEmpty;
    final isWorldwidePost = widget.post.locationId == null;
    final translatedWorldwide = ViewConstants.worldwide.tr();
    final worldwideLabel =
        translatedWorldwide.trim().isEmpty ? 'Worldwide' : translatedWorldwide;
    final locationLabel =
        widget.post.locationLabel ?? (isWorldwidePost ? worldwideLabel : null);
    final hasLocation =
        isWorldwidePost || (locationLabel != null && locationLabel.isNotEmpty);
    final hasMetadata = hasTopic || hasLocation;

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
                  horizontal: AppConstants.gap12Px.d,
                  vertical: AppConstants.gap12Px.d,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => AppRouter.push(
                          context,
                          UserProfileScreen(
                            id: widget.post.authorId,
                            name: authorName,
                            photoUrl: authorPhotoUrl,
                            authorTier: widget.post.authorTier,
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
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          authorName,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                          style: theme
                                              .themeData.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: theme.primaryText,
                                          ),
                                        ),
                                      ),
                                      UserTierBadge(
                                        tier: widget.post.authorTier,
                                      ),
                                      SizedBox(width: AppConstants.gap4Px.w),
                                      Text(
                                        '•',
                                        style: theme
                                            .themeData.textTheme.bodySmall
                                            ?.copyWith(
                                          color: theme.subText,
                                          fontSize: AppConstants.font12Px.f,
                                        ),
                                      ),
                                      SizedBox(width: AppConstants.gap4Px.w),
                                      Text(
                                        compactTime,
                                        style: theme
                                            .themeData.textTheme.bodySmall
                                            ?.copyWith(
                                          color: theme.subText,
                                          fontSize: AppConstants.font12Px.f,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (hasMetadata)
                                    Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: AppConstants.gap4Px.w,
                                      runSpacing: AppConstants.gap4Px.h,
                                      children: [
                                        if (hasTopic)
                                          GestureDetector(
                                            onTap: () {
                                              AppRouter.push(
                                                context,
                                                const SelectTopicScreen(),
                                              );
                                            },
                                            behavior: HitTestBehavior.opaque,
                                            child: Text(
                                              topicName,
                                              style: theme
                                                  .themeData.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: widget.post
                                                            .topicIsOfficial ==
                                                        true
                                                    ? theme.primary
                                                    : theme.subText,
                                                fontWeight: FontWeight.bold,
                                                fontSize:
                                                    AppConstants.font12Px.f,
                                              ),
                                            ),
                                          ),
                                        if (hasTopic && hasLocation)
                                          Text(
                                            '•',
                                            style: theme
                                                .themeData.textTheme.bodySmall
                                                ?.copyWith(
                                              color: theme.subText,
                                              fontSize: AppConstants.font12Px.f,
                                            ),
                                          ),
                                        if (hasLocation)
                                          Text(
                                            locationLabel ?? worldwideLabel,
                                            key: const ValueKey(
                                              'post_location_chip_label',
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme
                                                .themeData.textTheme.bodySmall
                                                ?.copyWith(
                                              color: theme.subText,
                                              fontWeight: FontWeight.bold,
                                              fontSize: AppConstants.font12Px.f,
                                            ),
                                          ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _showOptionsSheet(context),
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
                    horizontal: AppConstants.gap12Px.d,
                  ),
                  child: _buildExpandableText(
                    context,
                    theme,
                    postTitle: postTitle,
                  ),
                ),
              if (mediaItems.isNotEmpty) ...[
                if (hasTextSection) SizedBox(height: AppConstants.gap12Px.d),
                _buildImageGrid(context, theme, mediaItems),
              ],
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppConstants.gap16Px.d,
                  vertical: AppConstants.gap12Px.d,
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

    final postId = widget.post.id?.toString();
    final hasAutoplayVideo = _feedAutoplayVideoEntry != null && postId != null;
    if (!hasAutoplayVideo) {
      return card;
    }

    return VisibilityDetector(
      key: Key('post_card_$postId'),
      onVisibilityChanged: (info) {
        if (!mounted) return;
        _feedVideoCoordinator.onVisibilityChanged(
          postId,
          info.visibleFraction,
        );
      },
      child: card,
    );
  }

  String _formatCompactTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inDays >= 365) {
      return '${difference.inDays ~/ 365}y';
    }
    if (difference.inDays >= 7) {
      return '${difference.inDays ~/ 7}w';
    }
    if (difference.inDays >= 1) {
      return '${difference.inDays}d';
    }
    if (difference.inHours >= 1) {
      return '${difference.inHours}h';
    }
    if (difference.inMinutes >= 1) {
      return '${difference.inMinutes}m';
    }
    return '1m';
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
                child: TranslatedText(
                  isExpanded ? ViewConstants.seeLess : ViewConstants.seeMore,
                  style: AppFonts.text.copyWith(
                    color: theme.primaryText,
                    fontWeight: FontWeight.bold,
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

  void _showOptionsSheet(BuildContext context) {
    final parentContext = context;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => PostOptionsSheet(
        actions: _buildPostOptions(parentContext),
      ),
    );
  }

  List<PostOptionsAction> _buildPostOptions(BuildContext context) {
    if (_isOwnPost(context)) {
      return [
        PostOptionsAction(
          title: ViewConstants.delete,
          icon: Icons.delete_outline,
          foregroundColor: Colors.red,
          iconBackgroundColor: Colors.red.withAlpha(26),
          onTap: () {
            showNativePopup(
              context,
              title: ViewConstants.deletePost,
              description: ViewConstants.deletePostDescription,
              secondaryActionTitle: ViewConstants.cancel,
              primaryActionTitle: ViewConstants.delete,
              secondaryAction: () => AppRouter.pop(context),
              primaryAction: () async {
                final postId = widget.post.id;
                if (postId == null) return;

                final deleted = await widget.viewModel.deletePost(postId);
                if (!context.mounted) return;
                if (deleted) {
                  widget.onPostDeleted?.call();
                }
                if (context.mounted) {
                  AppRouter.pop(context);
                }
              },
            );
          },
        ),
      ];
    }

    return [
      PostOptionsAction(
        title: ViewConstants.hidePost,
        icon: Icons.visibility_off_outlined,
        onTap: () {
          if (widget.post.id == null) return;
          unawaited(_handleHidePost(widget.post.id!));
        },
      ),
      PostOptionsAction(
        title: ViewConstants.reportPost,
        icon: Icons.flag_outlined,
        onTap: () {
          unawaited(_openReportPostScreen(context));
        },
      ),
      PostOptionsAction(
        title: ViewConstants.blockUser,
        icon: Icons.block_outlined,
        foregroundColor: Colors.red,
        iconBackgroundColor: Colors.red.withAlpha(26),
        onTap: () {
          showNativePopup(
            context,
            title: ViewConstants.blockUser,
            description: ViewConstants.blockUserDescription,
            secondaryActionTitle: ViewConstants.cancel,
            primaryActionTitle: ViewConstants.blockUser,
            secondaryAction: () => AppRouter.pop(context),
            primaryAction: () {
              unawaited(_handleBlockUser());
              AppRouter.pop(context);
            },
          );
        },
      ),
    ];
  }

  Future<void> _openReportPostScreen(BuildContext context) async {
    final postId = widget.post.id;
    if (postId == null) return;

    await AppRouter.push(
      context,
      ReportContentScreen(
        title: ViewConstants.reportPost,
        prompt: ViewConstants.reportPostPrompt,
        successTitle: ViewConstants.postReported,
        onSubmit: (reason, description) => widget.viewModel.reportPost(
          ReportPostRequest(
            postId: postId,
            reason: reason,
            description: description,
          ),
        ),
      ),
    );
  }

  Future<void> _handleHidePost(int postId) async {
    final result = await widget.viewModel.hidePost(postId);
    if (!mounted) return;

    if (result is DataSuccess) {
      showToast(ViewConstants.postHidden);
      widget.onPostDeleted?.call();
      return;
    }

    showToast(result.error ?? ViewConstants.somethingWentWrong);
  }

  Future<void> _handleBlockUser() async {
    final result = await widget.viewModel.blockUser(widget.post.authorId);
    if (!mounted) return;

    if (result is DataSuccess) {
      showToast(ViewConstants.userBlocked);
      widget.onPostDeleted?.call();
      return;
    }

    showToast(result.error ?? ViewConstants.somethingWentWrong);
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
      child: Container(
        constraints: BoxConstraints(minWidth: 56.d),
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
                  isLiked ? theme.like : theme.subText,
                  BlendMode.srcIn,
                ),
                child: Image.asset(
                  isLiked ? AppAssets.pawFilled : AppAssets.pawOutlined,
                  width: AppConstants.gap20Px.w,
                  height: AppConstants.gap20Px.h,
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
            Gap(AppConstants.gap16Px.d),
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
              width: AppConstants.gap20Px.w,
              height: AppConstants.gap20Px.h,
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
    );
  }

  Widget _buildImageGrid(
      BuildContext context, BaseTheme theme, List<PostMedia> mediaItems) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final imageSize = screenWidth;
    final mediaDividerThickness = 2.d;
    final halfSize = (screenWidth - mediaDividerThickness) / 2;
    const minSingleMediaHeightFactor = 0.25;
    const maxSingleMediaHeightFactor = 0.55;
    final minSingleMediaHeight = screenHeight * minSingleMediaHeightFactor;
    final maxSingleMediaHeight = screenHeight * maxSingleMediaHeightFactor;

    if (mediaItems.length == 1) {
      final firstMedia = mediaItems[0];
      double singleMediaHeight = imageSize;
      if (firstMedia.width != null &&
          firstMedia.height != null &&
          firstMedia.width! > 0) {
        singleMediaHeight =
            (firstMedia.height! / firstMedia.width!) * screenWidth;
      }
      singleMediaHeight = singleMediaHeight
          .clamp(
            minSingleMediaHeight,
            maxSingleMediaHeight,
          )
          .toDouble();

      return ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: minSingleMediaHeight,
          maxHeight: maxSingleMediaHeight,
        ),
        child: Container(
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
        ),
      );
    }

    if (mediaItems.length == 2) {
      final twoMediaHeight = imageSize / 2;
      return Container(
        width: imageSize,
        height: twoMediaHeight,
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
                twoMediaHeight,
              ),
            ),
            Container(width: mediaDividerThickness, color: theme.surface),
            Expanded(
              child: _buildMediaTile(
                context,
                theme,
                mediaItems,
                1,
                halfSize,
                twoMediaHeight,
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
                  Container(
                      height: mediaDividerThickness, color: theme.surface),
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
            Container(width: mediaDividerThickness, color: theme.surface),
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
                  Container(width: mediaDividerThickness, color: theme.surface),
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
            Container(height: mediaDividerThickness, color: theme.surface),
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
                  Container(width: mediaDividerThickness, color: theme.surface),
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
    final isFeedAutoplayVideo =
        !widget.isDetailView && index == _feedAutoplayVideoIndex;
    final shouldRenderInlineVideo =
        mediaItem.isVideo && (widget.isDetailView || isFeedAutoplayVideo);
    final mediaContent = mediaItem.isVideo
        ? (shouldRenderInlineVideo
            ? _buildInlineVideo(
                index,
                mediaItem,
                width,
                height ?? placeholderHeight,
                useContain: false,
              )
            : _buildVideoThumbnail(
                mediaItem,
                width,
                height ?? placeholderHeight,
                isLoading: _loadingFeedVideoIndex == index,
              ))
        : _buildImageTile(
            context,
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
    final heroTagPrefix = _heroTagPrefixForRoute(context);

    AppRouter.push(
      context,
      ImageViewerScreen(
        mediaItems: imageMediaItems,
        initialIndex: imageIndex,
        heroTagPrefix: heroTagPrefix,
      ),
      transition: RouteTransition.fade,
    );
  }

  Future<void> _openFeedVideoViewer(
    BuildContext context,
    PostMedia mediaItem,
    int index,
  ) async {
    final autoplayVideoIndex = _feedAutoplayVideoIndex;
    final isAutoplayVideo = index == autoplayVideoIndex;
    final postId = widget.post.id?.toString();
    if (postId == null) return;

    Future<VideoPlayerController>? pendingLoad;
    var controller =
        _feedVideoControllers[index] ?? _peekVideoController(mediaItem);

    if (controller == null) {
      setState(() {
        _loadingFeedVideoIndex = index;
      });
      pendingLoad = _ensureFeedVideoController(
        bucket: AppConstants.communityStorageBucket,
        postId: postId,
        entry: MapEntry(index, mediaItem),
        signature: _buildFeedVideoSignature(postId, _feedVideoEntries),
        requestId: _feedVideoRequestId,
        isAutoplay: isAutoplayVideo,
      );
      controller = _peekVideoController(mediaItem);
    }

    if (controller == null && pendingLoad != null) {
      try {
        controller = await pendingLoad;
      } catch (_) {
        controller = null;
      }
    }

    try {
      if (controller == null || !context.mounted) return;

      if (mounted && _loadingFeedVideoIndex == index) {
        setState(() {
          _loadingFeedVideoIndex = null;
        });
      }

      if (isAutoplayVideo) {
        _feedVideoCoordinator.pauseAll();
      } else if (controller.value.isInitialized) {
        await controller.pause();
      }

      if (!context.mounted) return;

      await AppRouter.push(
        context,
        VideoViewerScreen(
          controller: controller,
          ownsController: false,
          mediaItem: mediaItem,
        ),
        transition: RouteTransition.fade,
      );

      if (mounted && isAutoplayVideo) {
        _feedVideoCoordinator.resumeEvaluation();
      }
    } catch (_) {
      if (context.mounted) {
        showToast(ViewConstants.somethingWentWrong);
      }
    } finally {
      if (mounted && _loadingFeedVideoIndex == index) {
        setState(() {
          _loadingFeedVideoIndex = null;
        });
      }
    }
  }

  String _heroTagPrefixForRoute(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route == null) {
      return widget.heroTagPrefix;
    }

    // Scope post-image Hero tags to the current route so they only pair with
    // the image viewer opened from this route, not unrelated route pops.
    return '${widget.heroTagPrefix}${route.hashCode}_';
  }

  Widget _buildImageTile(
      BuildContext context,
      BaseTheme theme,
      PostMedia mediaItem,
      double width,
      double? height,
      double? placeholderHeight,
      {bool useContain = false}) {
    final imageReference = mediaItem.url;
    final fit = useContain ? BoxFit.contain : BoxFit.cover;

    if (widget.post.isUploading) {
      return Image.file(
        File(imageReference),
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) => Container(
          width: width,
          height: height ?? placeholderHeight,
          color: theme.dividerColor,
        ),
      );
    }

    final image = S3CachedImage(
      key: Key(imageReference),
      media: mediaItem,
      bucket: AppConstants.communityStorageBucket,
      fit: fit,
      width: width,
      height: height,
      placeholder: Container(
        width: width,
        height: height ?? placeholderHeight,
        color: theme.dividerColor,
      ),
    );

    final heroTag = '${_heroTagPrefixForRoute(context)}$imageReference';
    return Hero(
      tag: heroTag,
      child: image,
    );
  }

  Widget _buildVideoThumbnail(
    PostMedia mediaItem,
    double width,
    double? height, {
    bool isLoading = false,
  }) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildVideoPlaceholder(
          mediaItem,
          width,
          height,
        ),
        if (isLoading)
          Container(
            color: Colors.black54,
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  String? _normalizedThumbnailUrl(PostMedia mediaItem) {
    final thumbnailUrl = mediaItem.thumbnailUrl?.trim();
    if (thumbnailUrl == null || thumbnailUrl.isEmpty) {
      return null;
    }
    return thumbnailUrl;
  }

  VideoPlayerController? _peekVideoController(PostMedia mediaItem) {
    if (widget.post.isUploading) {
      return null;
    }

    return _videoCache.peek(
      bucket: AppConstants.communityStorageBucket,
      mediaItem: mediaItem,
    );
  }

  Widget _buildVideoBackground(
    PostMedia mediaItem,
    double width,
    double? height, {
    BoxFit fit = BoxFit.cover,
  }) {
    final thumbnailReference = _normalizedThumbnailUrl(mediaItem);
    final thumbnailMedia = mediaItem.thumbnailMedia;
    final fallback = Container(
      width: width,
      height: height,
      color: Colors.black,
    );

    if (thumbnailReference == null || thumbnailMedia == null) {
      return fallback;
    }

    if (widget.post.isUploading) {
      return Image.file(
        File(thumbnailReference),
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }

    return S3CachedImage(
      key: Key(thumbnailReference),
      media: thumbnailMedia,
      bucket: AppConstants.communityStorageBucket,
      fit: fit,
      width: width,
      height: height,
      placeholder: fallback,
      errorWidget: fallback,
    );
  }

  Widget _buildInlineVideo(
    int index,
    PostMedia mediaItem,
    double width,
    double? height, {
    bool useContain = false,
  }) {
    final controller =
        _activeVideoControllers[index] ?? _peekVideoController(mediaItem);
    if (controller == null) {
      return _buildVideoPlaceholder(mediaItem, width, height);
    }

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        return Stack(
          fit: StackFit.expand,
          children: [
            _buildVideoBackground(
              mediaItem,
              width,
              height,
            ),
            if (value.isInitialized)
              ClipRect(
                child: FittedBox(
                  fit: useContain ? BoxFit.contain : BoxFit.cover,
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: value.size.width <= 0 ? width : value.size.width,
                    height: value.size.height <= 0
                        ? (height ?? width)
                        : value.size.height,
                    child: VideoPlayer(controller),
                  ),
                ),
              ),
            if (!value.isInitialized || !value.isPlaying)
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
            if (!widget.isDetailView &&
                _activeAutoplayVideoIndex == index &&
                value.isInitialized &&
                _onAutoplayMuteToggle != null)
              Positioned(
                right: AppConstants.gap12Px.w,
                bottom: AppConstants.gap12Px.h,
                child: GestureDetector(
                  onTap: _onAutoplayMuteToggle,
                  child: Container(
                    padding: EdgeInsets.all(AppConstants.gap8Px.w),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(128),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isActiveAutoplayVideoMuted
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

  Widget _buildVideoPlaceholder(
    PostMedia mediaItem,
    double width,
    double? height, {
    bool showSpinner = false,
  }) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildVideoBackground(
          mediaItem,
          width,
          height,
        ),
        Center(
          child: showSpinner
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Icon(
                  Icons.play_circle_outline,
                  color: Colors.white,
                  size: 44.d,
                ),
        ),
      ],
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
