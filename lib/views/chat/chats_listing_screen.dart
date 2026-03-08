import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:pet_assistant/views/chat/conversation_screen.dart';
import 'package:provider/provider.dart';

import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/config/theme/base.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/models/conversation_model.dart';
import 'package:pet_assistant/viewmodels/auth_view_model.dart';
import 'package:pet_assistant/viewmodels/conversations_view_model.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/popups/native_popup.dart';
import 'package:pet_assistant/widgets/profile_avatar.dart';

class ChatsListingScreen extends StatefulWidget {
  const ChatsListingScreen({super.key});

  @override
  State<ChatsListingScreen> createState() => _ChatsListingScreenState();
}

class _ChatsListingScreenState extends State<ChatsListingScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final Set<int> _selectedConversationIds = <int>{};
  late final ConversationsViewModel _conversationsViewModel;

  @override
  void initState() {
    super.initState();
    _conversationsViewModel = context.read<ConversationsViewModel>();
    _searchController.addListener(_handleSearchChanged);
    _scrollController.addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialConversations();
    });
  }

  @override
  void dispose() {
    _conversationsViewModel.stopListPolling();
    _searchController.removeListener(_handleSearchChanged);
    _scrollController.removeListener(_handleScroll);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;

    final currentUserId = context.read<AuthViewModel>().appUser?.id;
    if (currentUserId == null) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent * 0.85) {
      context.read<ConversationsViewModel>().loadMore(currentUserId);
    }
  }

  Future<void> _loadInitialConversations() async {
    final currentUserId = context.read<AuthViewModel>().appUser?.id;
    if (currentUserId == null) return;

    await _conversationsViewModel.loadConversations(currentUserId);
    if (!mounted) return;

    _conversationsViewModel.startListPolling(currentUserId);
  }

  bool get _hasSelection => _selectedConversationIds.isNotEmpty;

  void _toggleSelection(int conversationId) {
    setState(() {
      if (_selectedConversationIds.contains(conversationId)) {
        _selectedConversationIds.remove(conversationId);
      } else {
        _selectedConversationIds.add(conversationId);
      }
    });
  }

  void _clearSelection() {
    if (_selectedConversationIds.isEmpty) return;
    setState(() {
      _selectedConversationIds.clear();
    });
  }

  void _deleteSelectedConversations(int currentUserId) {
    if (_selectedConversationIds.isEmpty) return;

    showNativePopup(
      context,
      title: ViewConstants.deleteConversation,
      description: ViewConstants.deleteConversationDescription,
      secondaryActionTitle: ViewConstants.cancel,
      primaryActionTitle: ViewConstants.delete,
      secondaryAction: () {},
      primaryAction: () async {
        final selectedIds = _selectedConversationIds.toList(growable: false);
        _clearSelection();

        final viewModel = context.read<ConversationsViewModel>();
        for (final conversationId in selectedIds) {
          await viewModel.deleteConversation(conversationId, currentUserId);
        }
      },
    );
  }

  List<ConversationModel> _filteredConversations({
    required List<ConversationModel> conversations,
    required int currentUserId,
  }) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      return conversations;
    }

    return conversations.where((conversation) {
      final name =
          conversation.otherParticipantName(currentUserId)?.toLowerCase() ?? '';
      final preview = _previewText(conversation).toLowerCase();
      return name.contains(query) || preview.contains(query);
    }).toList();
  }

  String _previewText(ConversationModel conversation) {
    final content = conversation.lastMessageContent?.trim();
    if (content != null && content.isNotEmpty) {
      return content;
    }

    final mediaUrl = conversation.lastMessageMediaUrl?.trim();
    if (mediaUrl != null && mediaUrl.isNotEmpty) {
      return ViewConstants.photo.tr();
    }

    if (conversation.lastMessageId == null) {
      return '';
    }

    return ViewConstants.message.tr();
  }

  String _formatConversationTime(DateTime timestamp) {
    final now = DateTime.now();
    if (now.year == timestamp.year &&
        now.month == timestamp.month &&
        now.day == timestamp.day) {
      return DateFormat('h:mm a').format(timestamp);
    }

    final yesterday = now.subtract(const Duration(days: 1));
    if (yesterday.year == timestamp.year &&
        yesterday.month == timestamp.month &&
        yesterday.day == timestamp.day) {
      return ViewConstants.yesterday.tr();
    }

    if (now.year == timestamp.year) {
      return DateFormat('MMM d').format(timestamp);
    }

    return DateFormat('MMM d, yyyy').format(timestamp);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor =
        isDark ? const Color(0xFF2D3748) : const Color(0xFFF1F5F9);
    final searchBackground =
        isDark ? const Color(0xFF1F2937) : const Color(0xFFF3F4F6);
    final currentUser = context.watch<AuthViewModel>().appUser;

    return Scaffold(
      backgroundColor: isDark ? theme.background : theme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 420.w),
            child: Column(
              children: [
                CustomAppBar(
                  title: ViewConstants.messages,
                  leftIcon: _hasSelection
                      ? Icon(
                          Icons.close,
                          size: 20.d,
                          color: theme.subText,
                        )
                      : null,
                  rightAction: _hasSelection
                      ? Icon(
                          Icons.delete_outline,
                          size: 22.d,
                          color: theme.primaryText,
                        )
                      : null,
                  onLeftTap: _hasSelection ? _clearSelection : null,
                  onRightTap: _hasSelection && currentUser?.id != null
                      ? () => _deleteSelectedConversations(currentUser!.id!)
                      : null,
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppConstants.gap16Px.w,
                    AppConstants.gap12Px.h,
                    AppConstants.gap16Px.w,
                    AppConstants.gap8Px.h,
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: ViewConstants.searchConversations.tr(),
                      hintStyle: TextStyle(
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFF6B7280),
                        fontSize: AppConstants.font14Px.f,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: const Color(0xFF9CA3AF),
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
                  child: currentUser?.id == null
                      ? _ChatStatusState(
                          message: ViewConstants.somethingWentWrong.tr(),
                          theme: theme,
                        )
                      : Consumer<ConversationsViewModel>(
                          builder: (context, vm, _) {
                            final conversations = _filteredConversations(
                              conversations: vm.conversations,
                              currentUserId: currentUser!.id!,
                            );

                            if (vm.isLoading && vm.conversations.isEmpty) {
                              return Center(
                                child: CircularProgressIndicator(
                                  color: theme.primary,
                                ),
                              );
                            }

                            if (vm.errorMessage != null &&
                                vm.conversations.isEmpty) {
                              return _ChatStatusState(
                                message: vm.errorMessage!,
                                theme: theme,
                                actionIcon: Icons.refresh,
                                onAction: _loadInitialConversations,
                              );
                            }

                            if (conversations.isEmpty) {
                              return LayoutBuilder(
                                builder: (context, constraints) =>
                                    RefreshIndicator(
                                  onRefresh: _loadInitialConversations,
                                  color: theme.primary,
                                  child: ListView(
                                    controller: _scrollController,
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    children: [
                                      SizedBox(
                                        height: constraints.maxHeight,
                                        child: Center(
                                          child: _ChatStatusState(
                                            message: ViewConstants
                                                .noConversationsYet
                                                .tr(),
                                            theme: theme,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            return RefreshIndicator(
                              onRefresh: _loadInitialConversations,
                              color: theme.primary,
                              child: ListView.builder(
                                controller: _scrollController,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: EdgeInsets.only(
                                  bottom: AppConstants.gap16Px.h,
                                ),
                                itemCount: conversations.length +
                                    (vm.isLoadingMore ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (index >= conversations.length) {
                                    return Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: AppConstants.gap12Px.h,
                                      ),
                                      child: Center(
                                        child: SizedBox(
                                          width: 16.w,
                                          height: 16.w,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: theme.subText,
                                          ),
                                        ),
                                      ),
                                    );
                                  }

                                  final conversation = conversations[index];
                                  final isSelected = _selectedConversationIds
                                      .contains(conversation.id);
                                  final name = conversation
                                              .otherParticipantName(
                                                  currentUser.id!)
                                              ?.trim()
                                              .isNotEmpty ==
                                          true
                                      ? conversation.otherParticipantName(
                                          currentUser.id!)!
                                      : ViewConstants.unknown.tr();
                                  final avatarUrl =
                                      conversation.otherParticipantAvatar(
                                    currentUser.id!,
                                  );
                                  final preview = _previewText(conversation);
                                  final isUnread = conversation
                                      .hasUnreadMessage(currentUser.id!);

                                  return InkWell(
                                    onTap: () {
                                      if (_hasSelection) {
                                        _toggleSelection(conversation.id);
                                        return;
                                      }

                                      AppRouter.push(
                                        context,
                                        ConversationScreen(
                                          conversation: conversation,
                                        ),
                                      );
                                    },
                                    onLongPress: () =>
                                        _toggleSelection(conversation.id),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: AppConstants.gap16Px.w,
                                        vertical: AppConstants.gap12Px.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? theme.primary
                                                .withValues(alpha: 0.10)
                                            : Colors.transparent,
                                        border: Border(
                                          bottom:
                                              BorderSide(color: dividerColor),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          ProfileAvatar(
                                            url: avatarUrl,
                                            size: 48.w,
                                          ),
                                          SizedBox(
                                              width: AppConstants.gap12Px.w),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        name,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          color:
                                                              theme.primaryText,
                                                          fontSize: 15.f,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ),
                                                    SizedBox(
                                                      width:
                                                          AppConstants.gap8Px.w,
                                                    ),
                                                    Text(
                                                      _formatConversationTime(
                                                        conversation
                                                            .lastMessageAt,
                                                      ),
                                                      style: TextStyle(
                                                        color: isUnread
                                                            ? (isDark
                                                                ? const Color(
                                                                    0xFF9CA3AF)
                                                                : const Color(
                                                                    0xFF6B7280))
                                                            : (isDark
                                                                ? const Color(
                                                                    0xFF6B7280)
                                                                : const Color(
                                                                    0xFF9CA3AF)),
                                                        fontSize: AppConstants
                                                            .font12Px.f,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                SizedBox(height: 3.h),
                                                Text(
                                                  preview,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: isUnread
                                                        ? theme.primaryText
                                                        : (isDark
                                                            ? const Color(
                                                                0xFF9CA3AF)
                                                            : const Color(
                                                                0xFF6B7280)),
                                                    fontSize: 13.f,
                                                    fontWeight: isUnread
                                                        ? FontWeight.w600
                                                        : FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (isSelected) ...[
                                            SizedBox(
                                              width: AppConstants.gap10Px.w,
                                            ),
                                            Icon(
                                              Icons.check_circle,
                                              size: 20.d,
                                              color: theme.primary,
                                            ),
                                          ] else if (isUnread) ...[
                                            SizedBox(
                                              width: AppConstants.gap10Px.w,
                                            ),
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

class _ChatStatusState extends StatelessWidget {
  const _ChatStatusState({
    required this.message,
    required this.theme,
    this.actionIcon,
    this.onAction,
  });

  final String message;
  final BaseTheme theme;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppConstants.gap24Px.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppConstants.font14Px.f,
                color: theme.subText,
              ),
            ),
            if (actionIcon != null && onAction != null) ...[
              SizedBox(height: AppConstants.gap16Px.h),
              GestureDetector(
                onTap: onAction,
                child: Icon(
                  actionIcon,
                  color: theme.primary,
                  size: 32.d,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
