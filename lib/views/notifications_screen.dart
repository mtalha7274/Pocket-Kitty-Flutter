import 'package:flutter/material.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:provider/provider.dart';
import '../viewmodels/providers/theme_provider.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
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
                padding: EdgeInsets.symmetric(vertical: AppConstants.gap16Px.h),
                children: [
                  _buildNotificationItem(
                    context,
                    avatarBgColor: const Color(0xFFFFEDD5),
                    avatarTextColor: const Color(0xFFEA580C),
                    avatarText: "SJ",
                    icon: Icons.mode_comment,
                    highlightColor: unreadHighlightColor,
                    isUnread: true,
                    userName: "Sarah Jenkins ",
                    actionText: "replied to your post: ",
                    quoteText: '"Max decided the laundry basket is his new..."',
                    timeAgo: "2m ago",
                  ),
                  _buildNotificationItem(
                    context,
                    avatarBgColor: const Color(0xFFDBEAFE),
                    avatarTextColor: const Color(0xFF2563EB),
                    avatarText: "MD",
                    icon: Icons.mode_comment,
                    highlightColor: unreadHighlightColor,
                    isUnread: true,
                    userName: "Mike Davis ",
                    actionText: "commented on your photo: ",
                    quoteText: '"So cute! Hope you find Whiskers soon."',
                    timeAgo: "15m ago",
                  ),
                  _buildNotificationItem(
                    context,
                    avatarBgColor: const Color(0xFFF3E8FF),
                    avatarTextColor: const Color(0xFF9333EA),
                    avatarText: "EL",
                    icon: Icons.mode_comment,
                    iconBgColor: theme.primary,
                    highlightColor: Colors.white,
                    isUnread: false,
                    userName: "Emily Liu ",
                    actionText: "replied to your post: ",
                    quoteText: '"Thinking of Bella today. She was a gem."',
                    timeAgo: "1h ago",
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
                    userName: "Anna Kim and 12 others ",
                    actionText: "liked your story about Max.",
                    timeAgo: "3h ago",
                  ),
                ],
              ),
            ),
          ],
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
    required String userName,
    required String actionText,
    String? quoteText,
    required String timeAgo,
    Color? iconBgColor,
  }) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final primaryColor = theme.primary;
    final textColor =
        isUnread ? const Color(0xFF111827) : const Color(0xFF374151);
    final quoteColor = isUnread ? theme.subText : const Color(0xFF6B7280);

    List<TextSpan> spans = [
      TextSpan(
        text: userName,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: AppConstants.font14Px.f,
        ),
      ),
      TextSpan(
        text: actionText,
        style: TextStyle(fontSize: AppConstants.font14Px.f),
      ),
      if (quoteText != null)
        TextSpan(
          text: quoteText,
          style: TextStyle(
            color: quoteColor,
            fontSize: AppConstants.font14Px.f,
          ),
        ),
    ];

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
                width: 60.d,
                height: 60.d,
                decoration: BoxDecoration(
                  color: avatarBgColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
                alignment: Alignment.center,
                child: Text(
                  avatarText,
                  style: TextStyle(
                    color: avatarTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: AppConstants.font16Px.f,
                  ),
                ),
              ),
              Positioned(
                bottom: -2.d,
                right: -2.d,
                child: Container(
                  width: 24.d,
                  height: 24.d,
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
                    size: 14.d,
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
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: AppConstants.font12Px.f,
                      color: textColor,
                      height: 1.4,
                    ),
                    children: spans,
                  ),
                ),
                SizedBox(height: AppConstants.gap4Px.h),
                Text(
                  timeAgo,
                  style: TextStyle(
                    fontSize: AppConstants.font12Px.f,
                    color: theme.subText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
