import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme/fonts.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/utils/time_utils.dart';
import '../../models/post_models.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/link_rich_text.dart';
import '../../widgets/supabase_image.dart';
import '../../widgets/translated_text.dart';
import '../../../views/community/image_viewer_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final imageMediaItems = comment.mediaUrls ?? const <PostMedia>[];
    final initials = authorName
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0].toUpperCase() : '')
        .take(2)
        .join();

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
              if (authorPhotoUrl != null)
                ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: authorPhotoUrl!,
                    width: 36.d,
                    height: 36.d,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: 36.d,
                      height: 36.d,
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
                      children: [
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                authorName,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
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
                    if (comment.content.isNotEmpty &&
                        imageMediaItems.isNotEmpty)
                      SizedBox(height: AppConstants.gap8Px.h),
                    if (imageMediaItems.isNotEmpty)
                      _buildCommentImage(context, theme, imageMediaItems, 0),
                    if (imageMediaItems.isNotEmpty)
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
                                      isLiked ? theme.primary : theme.subText,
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
                                    fontWeight: FontWeight.w500,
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

  Widget _buildCommentImage(BuildContext context, BaseTheme theme,
      List<PostMedia> imageMediaItems, int index) {
    final mediaItem = imageMediaItems[index];
    final imageUrl = mediaItem.url;

    // Use dimensions from metadata if available (height max 300, matching post_card roughly)
    double? displayHeight;
    if (mediaItem.height != null && mediaItem.width != null) {
      final aspect = mediaItem.width! / mediaItem.height!;
      final screenWidth =
          MediaQuery.of(context).size.width - 64.w; // approx padding
      displayHeight = screenWidth / aspect;
      if (displayHeight > 300.h) displayHeight = 300.h;
    }

    return GestureDetector(
      onTap: () {
        if (comment.isUploading) return;
        AppRouter.push(
          context,
          ImageViewerScreen(
            imageReferences: imageMediaItems.map((m) => m.url).toList(),
            initialIndex: index,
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
}
