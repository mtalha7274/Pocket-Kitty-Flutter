import 'package:flutter/material.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';
import '../viewmodels/providers/theme_provider.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final primaryColor = theme.primary;
    final unreadHighlightColor = const Color(0xFFF0FDFD);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(
              title: ViewConstants.notifications,
            ),
            Expanded(
              child: ListView(
                children: [
                  _buildSectionHeader(
                      context, ViewConstants.recentNotifications),
                  _buildNotificationItem(
                    context,
                    avatarBgColor: const Color(0xFFFFEDD5),
                    avatarTextColor: const Color(0xFFEA580C),
                    avatarText: "SJ",
                    icon: Icons.mode_comment,
                    highlightColor: unreadHighlightColor,
                    isUnread: true,
                    content: RichText(
                      text: TextSpan(
                        style: TextStyle(
                            fontSize: AppConstants.font12Px.f,
                            color: const Color(0xFF111827),
                            height: 1.4),
                        children: [
                          const TextSpan(
                            text: "Sarah Jenkins ",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const TextSpan(text: "replied to your post: "),
                          TextSpan(
                            text:
                                '"Max decided the laundry basket is his new..."',
                            style: TextStyle(
                                color: const Color(0xFF6B7280),
                                fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                    timeAgo: "2m ago",
                    timeColor: primaryColor,
                    showImage: true,
                    imageUrl:
                        "https://lh3.googleusercontent.com/aida-public/AB6AXuCQxVM-UFtgtF67bH1kxTg8Pw99AINEY90grolCEbxxHbNrpAifljGVjV-wcbbzM8zzW1L7ss_4zFaxea4rByYBws8yuchhPIOChYeJ1UdtrdNseSJ318qmNpQe8nPp_7KWYEl46pxP5cqiGG3fCT8E7oSJNg_kdVWoJDq7t40ApEPx3Ia4AVI0pFk11t4qdxBuym6bsMgNc-oJhIa_tkYFEHnqjHh-FJAH1WJ_sR-hqPXUadGlMWiDI7aFwvxjwXxq-ipoJrkZSnOv",
                  ),
                  _buildNotificationItem(
                    context,
                    avatarBgColor: const Color(0xFFDBEAFE),
                    avatarTextColor: const Color(0xFF2563EB),
                    avatarText: "MD",
                    icon: Icons.mode_comment,
                    highlightColor: unreadHighlightColor,
                    isUnread: true,
                    content: RichText(
                      text: TextSpan(
                        style: TextStyle(
                            fontSize: AppConstants.font12Px.f,
                            color: const Color(0xFF111827),
                            height: 1.4),
                        children: [
                          const TextSpan(
                            text: "Mike Davis ",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const TextSpan(text: "commented on your photo: "),
                          TextSpan(
                            text: '"So cute! Hope you find Whiskers soon."',
                            style: TextStyle(
                                color: const Color(0xFF6B7280),
                                fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                    timeAgo: "15m ago",
                    timeColor: primaryColor,
                    showImage: true,
                    imageUrl:
                        "https://lh3.googleusercontent.com/aida-public/AB6AXuDaXDWO55NHm0I90qmWgwoJtjCd4d6s7AYYG1n0qlZmwLLGUsaPeE3VqUP5RaA6WPkBTRu1y7pJICV0iirOOP2y1Uyf1Xy6Ty09OlLZMD3v0zWuw1P26hXqHqYDuspMTri-z7ud1tcs1pXJl3ldBMthaZJji9OMnMGg1UUlVPT8jy2E7qJxm7jfLAMIZbzHD3Dq8m2FdaOoRHtF6M_4iSuEc8IUbCfcdclSAOler7dKq5Fvu_SrnNLVOJwVHSyl3WdTKZVfHh4M0fYC",
                  ),
                  _buildSectionHeader(context, ViewConstants.earlierToday),
                  _buildNotificationItem(
                    context,
                    avatarBgColor: const Color(0xFFF3E8FF),
                    avatarTextColor: const Color(0xFF9333EA),
                    avatarText: "EL",
                    icon: Icons.mode_comment,
                    iconBgColor: theme.primary,
                    highlightColor: Colors.white,
                    isUnread: false,
                    content: RichText(
                      text: TextSpan(
                        style: TextStyle(
                            fontSize: AppConstants.font12Px.f,
                            color: const Color(0xFF374151),
                            height: 1.4),
                        children: [
                          const TextSpan(
                            text: "Emily Liu ",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const TextSpan(text: "replied to your post: "),
                          TextSpan(
                            text: '"Thinking of Bella today. She was a gem."',
                            style: TextStyle(
                                color: const Color(0xFF6B7280),
                                fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                    timeAgo: "1h ago",
                    timeColor: const Color(0xFF9CA3AF),
                    showImage: true,
                    imageUrl:
                        "https://lh3.googleusercontent.com/aida-public/AB6AXuCQxVM-UFtgtF67bH1kxTg8Pw99AINEY90grolCEbxxHbNrpAifljGVjV-wcbbzM8zzW1L7ss_4zFaxea4rByYBws8yuchhPIOChYeJ1UdtrdNseSJ318qmNpQe8nPp_7KWYEl46pxP5cqiGG3fCT8E7oSJNg_kdVWoJDq7t40ApEPx3Ia4AVI0pFk11t4qdxBuym6bsMgNc-oJhIa_tkYFEHnqjHh-FJAH1WJ_sR-hqPXUadGlMWiDI7aFwvxjwXxq-ipoJrkZSnOv",
                    imageOpacity: 0.6,
                  ),
                  _buildNotificationItem(
                    context,
                    avatarBgColor: const Color(0xFFFCE7F3),
                    avatarTextColor: const Color(0xFFDB2777),
                    avatarText: "AK",
                    icon: Icons.favorite,
                    iconBgColor: const Color(0xFFF472B6),
                    highlightColor: Colors.white,
                    isUnread: false,
                    content: RichText(
                      text: TextSpan(
                        style: TextStyle(
                            fontSize: AppConstants.font12Px.f,
                            color: const Color(0xFF374151),
                            height: 1.4),
                        children: [
                          const TextSpan(
                            text: "Anna Kim ",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const TextSpan(text: "and "),
                          const TextSpan(
                            text: "12 others ",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const TextSpan(text: "liked your story about Max."),
                        ],
                      ),
                    ),
                    timeAgo: "3h ago",
                    timeColor: const Color(0xFF9CA3AF),
                    showImage: true,
                    imageUrl:
                        "https://lh3.googleusercontent.com/aida-public/AB6AXuCQxVM-UFtgtF67bH1kxTg8Pw99AINEY90grolCEbxxHbNrpAifljGVjV-wcbbzM8zzW1L7ss_4zFaxea4rByYBws8yuchhPIOChYeJ1UdtrdNseSJ318qmNpQe8nPp_7KWYEl46pxP5cqiGG3fCT8E7oSJNg_kdVWoJDq7t40ApEPx3Ia4AVI0pFk11t4qdxBuym6bsMgNc-oJhIa_tkYFEHnqjHh-FJAH1WJ_sR-hqPXUadGlMWiDI7aFwvxjwXxq-ipoJrkZSnOv",
                    imageOpacity: 0.6,
                  ),
                  _buildNotificationItem(
                    context,
                    avatarBgColor: const Color(0xFFCCFBF1),
                    avatarTextColor: const Color(0xFF0D9488),
                    avatarText: "PK",
                    icon: Icons.celebration,
                    iconBgColor: const Color(0xFF6366F1),
                    highlightColor: Colors.white,
                    isUnread: false,
                    content: RichText(
                      text: TextSpan(
                        style: TextStyle(
                            fontSize: AppConstants.font12Px.f,
                            color: const Color(0xFF374151),
                            height: 1.4),
                        children: [
                          const TextSpan(
                            text: "Pocket Kitty Community",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const TextSpan(
                              text:
                                  ": You've reached your first 100 likes! Keep sharing."),
                        ],
                      ),
                    ),
                    timeAgo: "6h ago",
                    timeColor: const Color(0xFF9CA3AF),
                    showImage: false,
                    trailingWidget: Container(
                      width: 48.d,
                      height: 48.d,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius:
                            BorderRadius.circular(AppConstants.radius10Px),
                      ),
                      child: Icon(
                        Icons.emoji_events,
                        color: const Color(0xFF818CF8),
                        size: 24.d,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String titleKey) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: AppConstants.gap16Px.w, vertical: AppConstants.gap12Px.h),
      color: const Color(0xFFF9FAFB).withAlpha(127),
      child: TranslatedText(
        titleKey,
        style: TextStyle(
          fontSize: AppConstants.font12Px.f,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF9CA3AF),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildNotificationItem(
    BuildContext context, {
    required Color avatarBgColor,
    required Color avatarTextColor,
    required String avatarText,
    required IconData icon,
    required Color highlightColor,
    required bool isUnread,
    required RichText content,
    required String timeAgo,
    required Color timeColor,
    Color? iconBgColor,
    bool showImage = false,
    String? imageUrl,
    double imageOpacity = 1.0,
    Widget? trailingWidget,
  }) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final primaryColor = theme.primary;

    return Container(
      color: highlightColor,
      padding: EdgeInsets.all(AppConstants.gap16Px.d),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 48.d,
                height: 48.d,
                decoration: BoxDecoration(
                  color: avatarBgColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(12),
                      blurRadius: 2,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  avatarText,
                  style: TextStyle(
                    color: avatarTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: AppConstants.font14Px.f,
                  ),
                ),
              ),
              Positioned(
                bottom: -2.d,
                right: -2.d,
                child: Container(
                  width: 20.d,
                  height: 20.d,
                  decoration: BoxDecoration(
                    color: iconBgColor ?? primaryColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isUnread ? const Color(0xFFF0FDFD) : Colors.white,
                      width: 2.d,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    icon,
                    size: 12.d,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(width: AppConstants.gap12Px.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                content,
                SizedBox(height: AppConstants.gap4Px.h),
                Text(
                  timeAgo,
                  style: TextStyle(
                    fontSize: AppConstants.font12Px.f,
                    fontWeight: isUnread ? FontWeight.w600 : FontWeight.w500,
                    color: timeColor,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: AppConstants.gap12Px.w),
          if (showImage && imageUrl != null)
            Container(
              width: 48.d,
              height: 48.d,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(AppConstants.radius10Px),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppConstants.radius10Px),
                child: Opacity(
                  opacity: imageOpacity,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(child: Icon(Icons.error_outline));
                    },
                  ),
                ),
              ),
            )
          else if (trailingWidget != null)
            trailingWidget,
        ],
      ),
    );
  }
}
