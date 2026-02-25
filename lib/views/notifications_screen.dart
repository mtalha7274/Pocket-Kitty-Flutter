import 'package:flutter/material.dart';
import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/utils/enums.dart';
import 'package:pet_assistant/core/utils/time_utils.dart';
import 'package:pet_assistant/models/notifications_models.dart';
import 'package:pet_assistant/viewmodels/notifications_view_model.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/widgets/translated_text.dart';
import 'package:provider/provider.dart';
import '../widgets/skeleton_loader.dart';
import '../views/community/notification_detail_screen.dart';
import '../views/sheets/notification_option_sheet.dart';
import '../viewmodels/providers/theme_provider.dart';
import '../config/theme/base.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsViewModel _viewModel;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<NotificationsViewModel>();
    _scrollController.addListener(_onScroll);
    _viewModel.setNotificationsScreenActive(true);
    _viewModel.ensureLoadedForScreen();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _viewModel.setNotificationsScreenActive(false);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent * 0.9) {
      _viewModel.loadMoreNotifications();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(title: ViewConstants.notifications),
            Expanded(
              child: Consumer<NotificationsViewModel>(
                builder: (context, vm, _) {
                  if (vm.isLoading && vm.notifications.isEmpty) {
                    return _buildLoadingSkeleton();
                  }

                  if (vm.errorMessage != null && vm.notifications.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            vm.errorMessage!,
                            style: TextStyle(
                              fontSize: AppConstants.font14Px.f,
                              color: context
                                  .read<ThemeProvider>()
                                  .baseTheme
                                  .subText,
                            ),
                          ),
                          SizedBox(height: AppConstants.gap16Px.h),
                          GestureDetector(
                            onTap: vm.refreshNotifications,
                            child: Icon(
                              Icons.refresh,
                              color: context
                                  .read<ThemeProvider>()
                                  .baseTheme
                                  .primary,
                              size: 32.d,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  if (vm.notifications.isEmpty) {
                    return Center(
                      child: TranslatedText(
                        ViewConstants.noNotifications,
                        style: TextStyle(
                          fontSize: AppConstants.font14Px.f,
                          color:
                              context.read<ThemeProvider>().baseTheme.subText,
                        ),
                      ),
                    );
                  }

                  return _buildNotificationsList(context, vm);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationsList(
      BuildContext context, NotificationsViewModel vm) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final unread = vm.notifications.where((n) => !n.isRead).toList();
    final read = vm.notifications.where((n) => n.isRead).toList();

    final sections = <_SectionItem>[];

    if (unread.isNotEmpty) {
      sections.add(_SectionItem.header(ViewConstants.newNotifications));
      for (final n in unread) {
        sections.add(_SectionItem.notification(n));
      }
    }

    if (read.isNotEmpty) {
      sections.add(_SectionItem.header(ViewConstants.earlierNotifications));
      for (final n in read) {
        sections.add(_SectionItem.notification(n));
      }
    }

    return RefreshIndicator(
      onRefresh: vm.refreshNotifications,
      color: theme.primary,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: sections.length + (vm.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= sections.length) {
            return Padding(
              padding: EdgeInsets.symmetric(vertical: AppConstants.gap12Px.h),
              child: Center(
                child: SizedBox(
                  width: 14.w,
                  height: 14.w,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.subText,
                  ),
                ),
              ),
            );
          }

          final section = sections[index];

          if (section.isHeader) {
            return _buildSectionHeader(context, section.headerKey!);
          }

          final notification = section.notification!;

          return GestureDetector(
            onTap: () async {
              final notificationId = notification.id;
              final isUnread = !notification.isRead;
              final didNavigate = await _openNotificationDetail(
                context,
                notification,
                vm: vm,
                onOpened: () {
                  if (isUnread && notificationId != null) {
                    vm.markAsRead(notificationId);
                  }
                },
              );
              if (!didNavigate && isUnread && notificationId != null) {
                vm.markAsRead(notificationId);
              }
            },
            child: _buildNotificationItem(context, theme, notification, vm),
          );
        },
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
    BuildContext context,
    BaseTheme theme,
    NotificationData notification,
    NotificationsViewModel vm,
  ) {
    final isUnread = !notification.isRead;
    final highlightColor = isUnread ? const Color(0xFFF0FDFD) : Colors.white;
    final textColor =
        isUnread ? const Color(0xFF111827) : const Color(0xFF374151);
    final icon = _iconForType(notification.type);
    final iconBgColor = _iconBgColorForType(notification.type, theme);
    final initials = _getInitials(notification.actorName);
    final avatarColors = _avatarColorsForType(notification.type);

    List<TextSpan> spans = [
      TextSpan(
        text: notification.title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: AppConstants.font14Px.f,
        ),
      ),
      if (notification.body.isNotEmpty)
        TextSpan(
          text: " ${notification.body}",
          style: TextStyle(
            color: theme.primaryText,
            fontSize: AppConstants.font14Px.f,
          ),
        ),
    ];

    return Container(
      color: highlightColor,
      padding: EdgeInsets.all(AppConstants.gap16Px.d),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 60.d,
                height: 60.d,
                decoration: BoxDecoration(
                  color: avatarColors.$1,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
                alignment: Alignment.center,
                child: notification.actorPhotoUrl != null
                    ? ClipOval(
                        child: Image.network(
                          notification.actorPhotoUrl!,
                          width: 60.d,
                          height: 60.d,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Text(
                            initials,
                            style: TextStyle(
                              color: avatarColors.$2,
                              fontWeight: FontWeight.bold,
                              fontSize: AppConstants.font16Px.f,
                            ),
                          ),
                        ),
                      )
                    : Text(
                        initials,
                        style: TextStyle(
                          color: avatarColors.$2,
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
                    color: iconBgColor,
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
                  notification.createdAt != null
                      ? formatTimeAgo(notification.createdAt!)
                      : '',
                  style: TextStyle(
                    fontSize: AppConstants.font12Px.f,
                    color: isUnread ? theme.primary : theme.subText,
                    fontWeight: isUnread ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _showNotificationOptions(context, vm, notification),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: EdgeInsets.only(left: AppConstants.gap8Px.w),
              child: Icon(
                Icons.more_horiz,
                color: theme.subText,
                size: 20.d,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showNotificationOptions(
    BuildContext context,
    NotificationsViewModel vm,
    NotificationData notification,
  ) {
    if (notification.id == null) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => NotificationOptionSheet(
        onDelete: () => vm.deleteNotification(notification.id!),
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: 8,
      itemBuilder: (context, index) {
        return Container(
          padding: EdgeInsets.all(AppConstants.gap16Px.d),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SkeletonLoader(
                width: 60.d,
                height: 60.d,
              ),
              SizedBox(width: AppConstants.gap12Px.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLoader(
                      width: 180.w,
                      height: AppConstants.font12Px.h,
                    ),
                    SizedBox(height: AppConstants.gap8Px.h),
                    SkeletonLoader(
                      width: 220.w,
                      height: AppConstants.font12Px.h,
                    ),
                    SizedBox(height: AppConstants.gap8Px.h),
                    SkeletonLoader(
                      width: 90.w,
                      height: AppConstants.font10Px.h,
                    ),
                  ],
                ),
              ),
              SizedBox(width: AppConstants.gap8Px.w),
              SkeletonLoader(
                width: 28.d,
                height: 10.d,
              ),
            ],
          ),
        );
      },
    );
  }

  Future<bool> _openNotificationDetail(
    BuildContext context,
    NotificationData notification, {
    required NotificationsViewModel vm,
    VoidCallback? onOpened,
  }) async {
    final postId = _readMetadataInt(notification.metadata, 'post_id');
    if (postId == null) return false;

    final targetCommentId =
        _readMetadataInt(notification.metadata, 'comment_id');
    final parentCommentId =
        _readMetadataInt(notification.metadata, 'parent_comment_id');

    vm.setNotificationsScreenActive(false);
    await AppRouter.push(
      context,
      NotificationDetailScreen(
        postId: postId,
        notificationType: notification.type,
        targetCommentId: targetCommentId,
        parentCommentId: parentCommentId,
        onOpened: onOpened,
      ),
    );
    vm.setNotificationsScreenActive(true);
    return true;
  }

  int? _readMetadataInt(Map<String, dynamic>? metadata, String key) {
    final value = metadata?[key];
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    if (value is double) return value.toInt();
    return null;
  }

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.postLike:
      case NotificationType.commentLike:
        return Icons.favorite;
      case NotificationType.comment:
      case NotificationType.commentReply:
        return Icons.mode_comment;
      case NotificationType.system:
        return Icons.celebration;
    }
  }

  Color _iconBgColorForType(NotificationType type, BaseTheme theme) {
    switch (type) {
      case NotificationType.postLike:
      case NotificationType.commentLike:
        return const Color(0xFFF472B6);
      case NotificationType.comment:
      case NotificationType.commentReply:
        return theme.primary;
      case NotificationType.system:
        return const Color(0xFF6366F1);
    }
  }

  (Color, Color) _avatarColorsForType(NotificationType type) {
    switch (type) {
      case NotificationType.postLike:
      case NotificationType.commentLike:
        return (const Color(0xFFFCE7F3), const Color(0xFFDB2777));
      case NotificationType.comment:
        return (const Color(0xFFDBEAFE), const Color(0xFF2563EB));
      case NotificationType.commentReply:
        return (const Color(0xFFFFEDD5), const Color(0xFFEA580C));
      case NotificationType.system:
        return (const Color(0xFFCCFBF1), const Color(0xFF0D9488));
    }
  }

  String _getInitials(String? name) {
    if (name == null || name.trim().isEmpty) return '??';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }
}

class _SectionItem {
  final bool isHeader;
  final String? headerKey;
  final NotificationData? notification;

  _SectionItem.header(this.headerKey)
      : isHeader = true,
        notification = null;

  _SectionItem.notification(this.notification)
      : isHeader = false,
        headerKey = null;
}
