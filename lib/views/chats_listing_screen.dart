import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';

class ChatsListingScreen extends StatelessWidget {
  const ChatsListingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor =
        isDark ? const Color(0xFF2D3748) : const Color(0xFFF1F5F9);
    final searchBackground =
        isDark ? const Color(0xFF1F2937) : const Color(0xFFF3F4F6);

    return Scaffold(
      backgroundColor: isDark ? theme.background : theme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 420.w),
            child: Column(
              children: [
                Container(
                  height: 56.h,
                  padding:
                      EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
                  decoration: BoxDecoration(
                    color: isDark
                        ? theme.background.withAlpha(242)
                        : theme.surface.withAlpha(242),
                    border: Border(
                      bottom: BorderSide(color: dividerColor),
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () => AppRouter.pop(context),
                          splashRadius: 20.d,
                          icon: Icon(
                            Icons.arrow_back_ios_new,
                            size: AppConstants.font20Px.f,
                            color: theme.primaryText,
                          ),
                        ),
                      ),
                      Text(
                        'Messages',
                        style: TextStyle(
                          color: theme.primaryText,
                          fontSize: AppConstants.font18Px.f,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppConstants.gap16Px.w,
                    AppConstants.gap12Px.h,
                    AppConstants.gap16Px.w,
                    AppConstants.gap8Px.h,
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search conversations',
                      hintStyle: TextStyle(
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFF6B7280),
                        fontSize: AppConstants.font14Px.f,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFF9CA3AF),
                        size: AppConstants.font20Px.f,
                      ),
                      filled: true,
                      fillColor: searchBackground,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: AppConstants.gap12Px.h,
                      ),
                      border: OutlineInputBorder(
                        borderSide: BorderSide.none,
                        borderRadius:
                            BorderRadius.circular(AppConstants.radius12Px.w),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: theme.primary.withAlpha(128),
                          width: 1.6,
                        ),
                        borderRadius:
                            BorderRadius.circular(AppConstants.radius12Px.w),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.only(bottom: AppConstants.gap16Px.h),
                    itemCount: _chatList.length,
                    itemBuilder: (context, index) {
                      final chat = _chatList[index];
                      return InkWell(
                        onTap: () {},
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppConstants.gap16Px.w,
                            vertical: AppConstants.gap12Px.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            border: Border(
                              bottom: BorderSide(color: dividerColor),
                            ),
                          ),
                          child: Row(
                            children: [
                              _ChatAvatar(
                                  chat: chat, isDark: isDark, theme: theme),
                              SizedBox(width: AppConstants.gap12Px.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            chat.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: theme.primaryText,
                                              fontSize: 15.f,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: AppConstants.gap8Px.w),
                                        Text(
                                          chat.time,
                                          style: TextStyle(
                                            color: chat.isUnread
                                                ? (isDark
                                                    ? const Color(0xFF9CA3AF)
                                                    : const Color(0xFF6B7280))
                                                : (isDark
                                                    ? const Color(0xFF6B7280)
                                                    : const Color(0xFF9CA3AF)),
                                            fontSize: AppConstants.font12Px.f,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 3.h),
                                    Text(
                                      chat.message,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: chat.isUnread
                                            ? theme.primaryText
                                            : (isDark
                                                ? const Color(0xFF9CA3AF)
                                                : const Color(0xFF6B7280)),
                                        fontSize: 13.f,
                                        fontWeight: chat.isUnread
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (chat.isUnread) ...[
                                SizedBox(width: AppConstants.gap10Px.w),
                                Container(
                                  width: 10.w,
                                  height: 10.w,
                                  decoration: BoxDecoration(
                                    color: theme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatAvatar extends StatelessWidget {
  const _ChatAvatar({
    required this.chat,
    required this.isDark,
    required this.theme,
  });

  final _ChatPreview chat;
  final bool isDark;
  final BaseTheme theme;

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: 48.w,
      height: 48.w,
      decoration: BoxDecoration(
        color: chat.avatarBackgroundColor,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: chat.avatarUrl != null
          ? Image.network(
              chat.avatarUrl!,
              fit: BoxFit.cover,
              width: 48.w,
              height: 48.w,
            )
          : Text(
              chat.initials,
              style: TextStyle(
                color: chat.avatarTextColor,
                fontSize: AppConstants.font16Px.f,
                fontWeight: FontWeight.w700,
              ),
            ),
    );

    return SizedBox(
      width: 52.w,
      height: 52.w,
      child: Stack(
        children: [
          Positioned.fill(child: avatar),
          if (chat.isOnline)
            Positioned(
              right: 2.w,
              bottom: 2.w,
              child: Container(
                width: 11.w,
                height: 11.w,
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? const Color(0xFF102216) : Colors.white,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChatPreview {
  const _ChatPreview({
    required this.name,
    required this.message,
    required this.time,
    required this.isUnread,
    required this.initials,
    required this.avatarBackgroundColor,
    required this.avatarTextColor,
    this.avatarUrl,
    this.isOnline = false,
  });

  final String name;
  final String message;
  final String time;
  final bool isUnread;
  final String initials;
  final String? avatarUrl;
  final bool isOnline;
  final Color avatarBackgroundColor;
  final Color avatarTextColor;
}

const List<_ChatPreview> _chatList = [
  _ChatPreview(
    name: 'Sarah Jenkins',
    message: 'Check out this photo of Max! 📸',
    time: '10:45 AM',
    isUnread: true,
    initials: 'SJ',
    avatarUrl:
        'https://lh3.googleusercontent.com/aida-public/AB6AXuCQxVM-UFtgtF67bH1kxTg8Pw99AINEY90grolCEbxxHbNrpAifljGVjV-wcbbzM8zzW1L7ss_4zFaxea4rByYBws8yuchhPIOChYeJ1UdtrdNseSJ318qmNpQe8nPp_7KWYEl46pxP5cqiGG3fCT8E7oSJNg_kdVWoJDq7t40ApEPx3Ia4AVI0pFk11t4qdxBuym6bsMgNc-oJhIa_tkYFEHnqjHh-FJAH1WJ_sR-hqPXUadGlMWiDI7aFwvxjwXxq-ipoJrkZSnOv',
    avatarBackgroundColor: Color(0xFFFFEDD5),
    avatarTextColor: Color(0xFFEA580C),
    isOnline: true,
  ),
  _ChatPreview(
    name: 'Mike Davis',
    message: 'Any updates on Whiskers?',
    time: '9:20 AM',
    isUnread: true,
    initials: 'MD',
    avatarBackgroundColor: Color(0xFFDBEAFE),
    avatarTextColor: Color(0xFF2563EB),
  ),
  _ChatPreview(
    name: 'Emily Liu',
    message: 'Thanks for the kind words ❤️',
    time: 'Yesterday',
    isUnread: false,
    initials: 'EL',
    avatarUrl:
        'https://lh3.googleusercontent.com/aida-public/AB6AXuDaXDWO55NHm0I90qmWgwoJtjCd4d6s7AYYG1n0qlZmwLLGUsaPeE3VqUP5RaA6WPkBTRu1y7pJICV0iirOOP2y1Uyf1Xy6Ty09OlLZMD3v0zWuw1P26hXqHqYDuspMTri-z7ud1tcs1pXJl3ldBMthaZJji9OMnMGg1UUlVPT8jy2E7qJxm7jfLAMIZbzHD3Dq8m2FdaOoRHtF6M_4iSuEc8IUbCfcdclSAOler7dKq5Fvu_SrnNLVOJwVHSyl3WdTKZVfHh4M0fYC',
    avatarBackgroundColor: Color(0xFFF3E8FF),
    avatarTextColor: Color(0xFF9333EA),
  ),
  _ChatPreview(
    name: 'Kitty Park Admin',
    message: 'Reminder: Community meet-up this Saturday!',
    time: 'Tue',
    isUnread: false,
    initials: 'KP',
    avatarBackgroundColor: Color(0xFFFCE7F3),
    avatarTextColor: Color(0xFFDB2777),
  ),
  _ChatPreview(
    name: 'Dr. Roberts (Vet)',
    message: 'Appointment confirmed for 2 PM.',
    time: 'Mon',
    isUnread: false,
    initials: 'DR',
    avatarBackgroundColor: Color(0xFFDCFCE7),
    avatarTextColor: Color(0xFF16A34A),
  ),
  _ChatPreview(
    name: 'Jake Smith',
    message: 'Is the dog park usually busy at 5?',
    time: 'Last week',
    isUnread: false,
    initials: 'JS',
    avatarBackgroundColor: Color(0xFFFEF9C3),
    avatarTextColor: Color(0xFFCA8A04),
  ),
];
