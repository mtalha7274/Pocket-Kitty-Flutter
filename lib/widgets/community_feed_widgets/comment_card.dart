import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../config/theme/fonts.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/utils/community_video_controller_cache.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/utils/time_utils.dart';
import '../../core/utils/ui_utils.dart';
import '../../models/post_models.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../views/community/user_profile_screen.dart';
import '../../widgets/link_rich_text.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/supabase_image.dart';
import '../../widgets/translated_text.dart';
import '../../widgets/user_tier_badge.dart';
import '../../../views/community/image_viewer_screen.dart';
import '../../../views/feed/video_viewer_screen.dart';

class CommentCard extends StatelessWidget {
  final PostComment comment;
  final String authorName;
  final String? authorPhotoUrl;
  final VoidCallback? onLikeTap;
  final VoidCallback? onReplyTap;
  final VoidCallback? onMoreTap;

  const CommentCard({
    super.key,
    required this.comment,
    required this.authorName,
    this.authorPhotoUrl,
    this.onLikeTap,
    this.onReplyTap,
    this.onMoreTap,
  });

  void _openAuthorProfile(BuildContext context) {
    AppRouter.push(
      context,
      UserProfileScreen(
        id: comment.authorId,
        name: authorName,
        photoUrl: authorPhotoUrl,
        authorTier: comment.authorTier,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final mediaItems = comment.mediaUrls ?? const <PostMedia>[];
    final timeAgo = comment.createdAt != null
        ? formatTimeAgo(comment.createdAt!)
        : ViewConstants.unknownTime.tr();

    final isLiked = comment.isLikedByMe;
    final likesCount = comment.likesCount;

    return Opacity(
      opacity: comment.isUploading ? 0.5 : 1.0,
      child: IgnorePointer(
        ignoring: comment.isUploading,
        child: Padding(
          padding: EdgeInsets.symmetric(
              vertical: AppConstants.gap12Px.h,
              horizontal: AppConstants.gap16Px.w),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => _openAuthorProfile(context),
                child: ProfileAvatar(
                  url: authorPhotoUrl,
                  size: 36.d,
                ),
              ),
              SizedBox(width: AppConstants.gap12Px.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _openAuthorProfile(context),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Flexible(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          authorName,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: AppConstants.font14Px.f,
                                            fontWeight: FontWeight.bold,
                                            color: theme.primaryText,
                                          ),
                                        ),
                                      ),
                                      UserTierBadge(tier: comment.authorTier),
                                    ],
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
                          ),
                        ),
                        if (onMoreTap != null && !comment.isUploading)
                          GestureDetector(
                            onTap: onMoreTap,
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
                    SizedBox(height: AppConstants.gap4Px.h),
                    if (comment.content.isNotEmpty)
                      LinkRichText(
                        text: comment.content,
                        style: AppFonts.text,
                        theme: theme,
                      ),
                    if (comment.content.isNotEmpty && mediaItems.isNotEmpty)
                      SizedBox(height: AppConstants.gap8Px.h),
                    if (mediaItems.isNotEmpty)
                      _buildCommentMedia(context, theme, mediaItems, 0),
                    if (mediaItems.isNotEmpty)
                      SizedBox(height: AppConstants.gap8Px.h),
                    SizedBox(height: AppConstants.gap8Px.h),
                    Row(
                      children: [
                        if (onReplyTap != null)
                          GestureDetector(
                            onTap: onReplyTap,
                            child: TranslatedText(
                              ViewConstants.reply,
                              style: TextStyle(
                                fontSize: AppConstants.font12Px.f,
                                fontWeight: FontWeight.w600,
                                color: theme.subText,
                              ),
                            ),
                          ),
                        if (onReplyTap != null)
                          SizedBox(width: AppConstants.gap16Px.w),
                        if (onLikeTap != null)
                          GestureDetector(
                            onTap: onLikeTap,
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
                                      isLiked ? theme.like : theme.subText,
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
                                  likesCount.toString(),
                                  style: TextStyle(
                                    fontSize: AppConstants.font12Px.f,
                                    fontWeight: FontWeight.bold,
                                    color: theme.subText,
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
        ),
      ),
    );
  }

  Widget _buildCommentMedia(BuildContext context, BaseTheme theme,
      List<PostMedia> mediaItems, int index) {
    final mediaItem = mediaItems[index];
    if (mediaItem.isVideo) {
      return _buildCommentVideo(context, theme, mediaItem);
    }

    final imageUrl = mediaItem.url;

    double? displayHeight;
    if (mediaItem.height != null && mediaItem.width != null) {
      final aspect = mediaItem.width! / mediaItem.height!;
      final screenWidth = MediaQuery.of(context).size.width - 64.w;
      displayHeight = screenWidth / aspect;
      if (displayHeight > 300.h) displayHeight = 300.h;
    }

    return GestureDetector(
      onTap: () {
        if (comment.isUploading) return;
        final imageMediaItems =
            mediaItems.where((media) => media.isImage).toList();
        final imageIndex =
            mediaItems.take(index).where((media) => media.isImage).length;
        AppRouter.push(
          context,
          ImageViewerScreen(
            imageReferences: imageMediaItems.map((m) => m.url).toList(),
            initialIndex: imageIndex,
          ),
          transition: RouteTransition.fade,
        );
      },
      child: Hero(
        tag: 'image_$imageUrl',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppConstants.radius10Px),
          child: comment.isUploading
              ? Image.file(
                  File(imageUrl),
                  width: double.infinity,
                  height: displayHeight,
                  fit: BoxFit.cover,
                )
              : SupabaseImage(
                  key: Key(imageUrl),
                  imageReference: imageUrl,
                  bucket: AppConstants.communityStorageBucket,
                  width: double.infinity,
                  height: displayHeight,
                  fit: BoxFit.cover,
                  placeholder: Container(
                    width: double.infinity,
                    height: displayHeight ?? 200.h,
                    color: theme.dividerColor,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildCommentVideo(
    BuildContext context,
    BaseTheme theme,
    PostMedia mediaItem,
  ) {
    final thumbnailReference = mediaItem.thumbnailUrl;
    double? displayHeight;
    if (mediaItem.height != null && mediaItem.width != null) {
      final aspect = mediaItem.width! / mediaItem.height!;
      final screenWidth = MediaQuery.of(context).size.width - 64.w;
      displayHeight = screenWidth / aspect;
      if (displayHeight > 300.h) displayHeight = 300.h;
    }

    final placeholder = Container(
      width: double.infinity,
      height: displayHeight ?? 200.h,
      color: Colors.black,
      child: Center(
        child: Icon(
          Icons.play_circle_outline,
          color: Colors.white,
          size: 44.d,
        ),
      ),
    );

    final thumbnail = comment.isUploading
        ? (thumbnailReference != null
            ? Image.file(
                File(thumbnailReference),
                width: double.infinity,
                height: displayHeight,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => placeholder,
              )
            : placeholder)
        : (thumbnailReference != null
            ? SupabaseImage(
                key: Key(thumbnailReference),
                imageReference: thumbnailReference,
                bucket: AppConstants.communityStorageBucket,
                width: double.infinity,
                height: displayHeight,
                fit: BoxFit.cover,
                placeholder: placeholder,
                errorWidget: placeholder,
              )
            : placeholder);

    return GestureDetector(
      onTap: () => _openVideoViewer(context, mediaItem),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppConstants.radius10Px),
        child: Stack(
          children: [
            thumbnail,
            Positioned.fill(
              child: Center(
                child: Icon(
                  Icons.play_circle_outline,
                  color: Colors.white,
                  size: 44.d,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openVideoViewer(
      BuildContext context, PostMedia mediaItem) async {
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    var isLoadingDialogVisible = true;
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

    VideoPlayerController? controller;

    try {
      controller =
          await CommunityVideoControllerCache.instance.acquireConfigured(
        bucket: AppConstants.communityStorageBucket,
        storagePath: mediaItem.url,
        volume: 1,
      );
      if (isLoadingDialogVisible) {
        rootNavigator.pop();
        isLoadingDialogVisible = false;
      }

      if (!context.mounted) {
        return;
      }

      await AppRouter.push(
        context,
        VideoViewerScreen(
          controller: controller,
          ownsController: false,
          thumbnailUrl: mediaItem.thumbnailUrl,
          thumbnailWidth: mediaItem.thumbnailWidth,
          thumbnailHeight: mediaItem.thumbnailHeight,
        ),
        transition: RouteTransition.fade,
      );
    } catch (_) {
      if (isLoadingDialogVisible) {
        rootNavigator.pop();
        isLoadingDialogVisible = false;
      }
      showToast(ViewConstants.somethingWentWrong);
    } finally {
      if (controller != null) {
        CommunityVideoControllerCache.instance.release(
          bucket: AppConstants.communityStorageBucket,
          storagePath: mediaItem.url,
        );
      }
    }
  }
}
