import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/utils/enums.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/core/utils/ui_utils.dart';
import 'package:pet_assistant/injection_container.dart';
import 'package:pet_assistant/models/conversation_model.dart';
import 'package:pet_assistant/models/message_model.dart';
import 'package:pet_assistant/viewmodels/auth_view_model.dart';
import 'package:pet_assistant/viewmodels/conversations_view_model.dart';
import 'package:pet_assistant/viewmodels/messages_view_model.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';
import 'package:pet_assistant/views/community/user_profile_screen.dart';
import 'package:pet_assistant/widgets/action_input_tile.dart';
import 'package:pet_assistant/widgets/custom_app_bar.dart';
import 'package:pet_assistant/widgets/link_rich_text.dart';
import 'package:pet_assistant/widgets/profile_avatar.dart';
import 'package:pet_assistant/widgets/supabase_image.dart';
import 'package:pet_assistant/views/community/image_viewer_screen.dart';

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({
    super.key,
    required this.conversation,
    this.conversationResolver,
  });

  final ConversationModel conversation;
  final Future<ConversationModel?> Function()? conversationResolver;

  @override
  State<ConversationScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ConversationScreen> {
  static const Color _primaryColor = Color(0xFF48D1CC);

  final ImagePicker _imagePicker = ImagePicker();
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _messageController = TextEditingController();

  late final MessagesViewModel _messagesViewModel;
  late ConversationModel _conversation;

  Future<ConversationModel?>? _resolveConversationFuture;
  bool _isPreparingConversation = false;
  String? _conversationSetupError;
  String? _lastTailKey;
  String? _lastErrorMessage;

  @override
  void initState() {
    super.initState();
    _messagesViewModel = sl<MessagesViewModel>();
    _messagesViewModel.addListener(_handleMessagesChanged);
    _scrollController.addListener(_handleScroll);
    _messageController.addListener(_handleComposerChanged);
    _conversation = widget.conversation;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeConversation();
    });
  }

  @override
  void dispose() {
    _messagesViewModel.removeListener(_handleMessagesChanged);
    _messagesViewModel.stopPolling();
    _messagesViewModel.clearState(notify: false);
    _scrollController.removeListener(_handleScroll);
    _messageController.removeListener(_handleComposerChanged);
    _scrollController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  int? get _currentUserId => context.read<AuthViewModel>().appUser?.id;

  void _handleComposerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _handleMessagesChanged() {
    final messages = _messagesViewModel.messages;
    final tailKey = messages.isEmpty ? null : _messageUiId(messages.last);
    if (tailKey != null && tailKey != _lastTailKey) {
      _jumpToBottomOnNextFrame();
    }
    _lastTailKey = tailKey;
    _syncConversationPreview(messages);

    final errorMessage = _messagesViewModel.errorMessage;
    if (!mounted || errorMessage == null || errorMessage == _lastErrorMessage) {
      _lastErrorMessage = errorMessage;
      return;
    }

    _lastErrorMessage = errorMessage;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(errorMessage)),
    );
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) {
      return;
    }

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 120.h) {
      _loadOlderMessages();
    }
  }

  Future<void> _initializeConversation() async {
    final currentUserId = _currentUserId;
    if (currentUserId == null) {
      return;
    }

    if (mounted) {
      setState(() {
        _isPreparingConversation = true;
        _conversationSetupError = null;
      });
    }

    final activeConversation = await _ensureConversation();
    if (!mounted) {
      return;
    }

    if (activeConversation == null) {
      setState(() {
        _isPreparingConversation = false;
        _conversationSetupError =
            context.read<ConversationsViewModel>().errorMessage ??
                ViewConstants.somethingWentWrong.tr();
      });
      return;
    }

    await _messagesViewModel.loadMessages(activeConversation.id);
    if (!mounted) {
      return;
    }
    _messagesViewModel.startPolling();

    await _markConversationAsRead(currentUserId);
    if (!mounted) {
      return;
    }

    setState(() {
      _isPreparingConversation = false;
    });
  }

  Future<void> _reloadConversation() async {
    await _initializeConversation();
  }

  Future<void> _loadOlderMessages() async {
    if (_messagesViewModel.isLoadingMore ||
        !_messagesViewModel.hasMore ||
        _messagesViewModel.messages.isEmpty ||
        !_scrollController.hasClients) {
      return;
    }

    final beforeOffset = _scrollController.offset;
    final beforeMaxExtent = _scrollController.position.maxScrollExtent;

    await _messagesViewModel.loadOlderMessages();
    if (!mounted || !_scrollController.hasClients) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }

      final afterMaxExtent = _scrollController.position.maxScrollExtent;
      final targetOffset = beforeOffset + (afterMaxExtent - beforeMaxExtent);
      _scrollController.jumpTo(
        targetOffset.clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        ),
      );
    });
  }

  Future<void> _markConversationAsRead(int currentUserId) async {
    final wasUpdated = await _messagesViewModel.markAsRead(currentUserId);
    if (!mounted || !wasUpdated) {
      return;
    }

    final currentConversation = _latestConversation();
    final shouldUpdatePreview =
        currentConversation.lastMessageSenderId != null &&
            currentConversation.lastMessageSenderId != currentUserId &&
            currentConversation.lastMessageStatus == MessageStatus.unread.value;
    if (!shouldUpdatePreview) {
      return;
    }

    final updatedConversation = _copyConversation(
      currentConversation,
      lastMessageStatus: MessageStatus.read.value,
    );
    _conversation = updatedConversation;
    context
        .read<ConversationsViewModel>()
        .replaceConversation(updatedConversation);
  }

  Future<void> _handleSendPressed() async {
    final currentUserId = _currentUserId;
    final text = _messageController.text.trim();
    if (currentUserId == null || text.isEmpty || _isPreparingConversation) {
      return;
    }

    setState(() {
      _messageController.clear();
    });

    final activeConversation = await _ensureConversation();
    if (!mounted || activeConversation == null) {
      setState(() {
        _messageController.text = text;
        _messageController.selection = TextSelection.collapsed(
          offset: _messageController.text.length,
        );
      });
      return;
    }

    if (_messagesViewModel.conversationId != activeConversation.id) {
      await _messagesViewModel.loadMessages(activeConversation.id);
      if (!mounted) {
        return;
      }
    }

    final sentMessage = await _messagesViewModel.sendMessage(
      senderId: currentUserId,
      content: text,
    );
    if (!mounted || sentMessage == null) {
      if (_messageController.text.trim().isEmpty) {
        setState(() {
          _messageController.text = text;
          _messageController.selection = TextSelection.collapsed(
            offset: _messageController.text.length,
          );
        });
      }
      return;
    }

    final updatedConversation = _conversationFromMessage(
      base: _latestConversation(),
      message: sentMessage,
    );
    _conversation = updatedConversation;
    context.read<ConversationsViewModel>().refreshConversation(
          updatedConversation,
        );
  }

  Future<void> _handleAttachmentTap() async {
    if (_messagesViewModel.isUploadingMedia || _isPreparingConversation) {
      return;
    }

    final currentUserId = _currentUserId;
    if (currentUserId == null) {
      return;
    }

    final activeConversation = await _ensureConversation();
    if (!mounted || activeConversation == null) {
      return;
    }

    if (_messagesViewModel.conversationId != activeConversation.id) {
      await _messagesViewModel.loadMessages(activeConversation.id);
      if (!mounted) {
        return;
      }
    }

    final pickedFile = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (pickedFile == null || !mounted) {
      return;
    }

    final sentMessage = await _messagesViewModel.sendImageMessage(
      senderId: currentUserId,
      filePath: pickedFile.path,
    );
    if (!mounted || sentMessage == null) {
      return;
    }

    final updatedConversation = _conversationFromMessage(
      base: _latestConversation(),
      message: sentMessage,
    );
    _conversation = updatedConversation;
    context.read<ConversationsViewModel>().refreshConversation(
          updatedConversation,
        );
  }

  Future<ConversationModel?> _ensureConversation() async {
    if (_conversation.id > 0) {
      return _conversation;
    }

    if (widget.conversationResolver == null) {
      return null;
    }

    _resolveConversationFuture ??= widget.conversationResolver!.call();
    final resolvedConversation = await _resolveConversationFuture;
    if (resolvedConversation == null) {
      _resolveConversationFuture = null;
      return null;
    }

    if (!mounted) {
      return resolvedConversation;
    }

    final hydratedConversation = _hydrateConversation(resolvedConversation);
    if (_conversation.id != hydratedConversation.id) {
      setState(() {
        _conversation = hydratedConversation;
      });
    } else {
      _conversation = hydratedConversation;
    }

    return _conversation;
  }

  void _syncConversationPreview(List<MessageModel> messages) {
    if (!mounted || messages.isEmpty) {
      return;
    }

    MessageModel? latestServerMessage;
    for (var index = messages.length - 1; index >= 0; index--) {
      final message = messages[index];
      if (message.id > 0) {
        latestServerMessage = message;
        break;
      }
    }

    if (latestServerMessage == null) {
      return;
    }

    final currentConversation = _latestConversation();
    final hasChanged = currentConversation.lastMessageId !=
            latestServerMessage.id ||
        currentConversation.lastMessageStatus !=
            latestServerMessage.messageStatus ||
        currentConversation.lastMessageContent != latestServerMessage.content ||
        currentConversation.lastMessageMediaUrl !=
            latestServerMessage.mediaUrl ||
        currentConversation.lastMessageAt != latestServerMessage.createdAt;
    if (!hasChanged) {
      return;
    }

    final updatedConversation = _conversationFromMessage(
      base: currentConversation,
      message: latestServerMessage,
    );
    _conversation = updatedConversation;

    final conversationsViewModel = context.read<ConversationsViewModel>();
    if (currentConversation.lastMessageId == latestServerMessage.id) {
      conversationsViewModel.replaceConversation(updatedConversation);
    } else {
      conversationsViewModel.refreshConversation(updatedConversation);
    }
  }

  ConversationModel _hydrateConversation(ConversationModel resolved) {
    final currentUserId = _currentUserId;
    if (currentUserId == null) {
      return resolved;
    }

    if (resolved.participant1Id == currentUserId) {
      return resolved.copyWith(
        participant2Name:
            resolved.participant2Name ?? _conversation.participant2Name,
        participant2Avatar:
            resolved.participant2Avatar ?? _conversation.participant2Avatar,
      );
    }

    if (resolved.participant2Id == currentUserId) {
      return resolved.copyWith(
        participant1Name:
            resolved.participant1Name ?? _conversation.participant1Name,
        participant1Avatar:
            resolved.participant1Avatar ?? _conversation.participant1Avatar,
      );
    }

    return resolved;
  }

  ConversationModel _latestConversation() {
    final conversations = context.read<ConversationsViewModel>().conversations;
    final index = conversations.indexWhere(
      (conversation) => conversation.id == _conversation.id,
    );
    if (index == -1) {
      return _conversation;
    }

    return conversations[index];
  }

  ConversationModel _conversationFromMessage({
    required ConversationModel base,
    required MessageModel message,
  }) {
    return _copyConversation(
      base,
      lastMessageId: message.id,
      lastMessageAt: message.createdAt,
      lastMessageContent: message.content,
      clearLastMessageContent: message.content == null,
      lastMessageMediaUrl: message.mediaUrl,
      clearLastMessageMediaUrl: message.mediaUrl == null,
      lastMessageSenderId: message.senderId,
      lastMessageStatus: message.messageStatus,
    );
  }

  ConversationModel _copyConversation(
    ConversationModel base, {
    int? lastMessageId,
    bool clearLastMessageId = false,
    DateTime? lastMessageAt,
    String? lastMessageContent,
    bool clearLastMessageContent = false,
    String? lastMessageMediaUrl,
    bool clearLastMessageMediaUrl = false,
    int? lastMessageSenderId,
    bool clearLastMessageSenderId = false,
    String? lastMessageStatus,
    bool clearLastMessageStatus = false,
  }) {
    return ConversationModel(
      id: base.id,
      participant1Id: base.participant1Id,
      participant2Id: base.participant2Id,
      lastMessageId:
          clearLastMessageId ? null : lastMessageId ?? base.lastMessageId,
      lastMessageAt: lastMessageAt ?? base.lastMessageAt,
      deletedAtByParticipant1: base.deletedAtByParticipant1,
      deletedAtByParticipant2: base.deletedAtByParticipant2,
      createdAt: base.createdAt,
      participant1Name: base.participant1Name,
      participant1Avatar: base.participant1Avatar,
      participant2Name: base.participant2Name,
      participant2Avatar: base.participant2Avatar,
      lastMessageContent: clearLastMessageContent
          ? null
          : lastMessageContent ?? base.lastMessageContent,
      lastMessageMediaUrl: clearLastMessageMediaUrl
          ? null
          : lastMessageMediaUrl ?? base.lastMessageMediaUrl,
      lastMessageSenderId: clearLastMessageSenderId
          ? null
          : lastMessageSenderId ?? base.lastMessageSenderId,
      lastMessageStatus: clearLastMessageStatus
          ? null
          : lastMessageStatus ?? base.lastMessageStatus,
    );
  }

  void _jumpToBottomOnNextFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }
      _scrollController.jumpTo(0);
    });
  }

  String _conversationName(int currentUserId) {
    final name = _conversation.otherParticipantName(currentUserId)?.trim();
    if (name == null || name.isEmpty) {
      return ViewConstants.unknown.tr();
    }
    return name;
  }

  String _messageUiId(MessageModel message) =>
      message.uiId ?? message.id.toString();

  Future<void> _handleMessageLongPress(String text) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) {
      return;
    }

    await Clipboard.setData(ClipboardData(text: trimmedText));
    showToast(ViewConstants.copiedToClipboard);
  }

  void _openParticipantProfile() {
    final currentUserId = _currentUserId;
    if (currentUserId == null) {
      return;
    }

    AppRouter.push(
      context,
      UserProfileScreen(
        id: _conversation.otherParticipantId(currentUserId),
        name: _conversationName(currentUserId),
        photoUrl: _conversation.otherParticipantAvatar(currentUserId),
        showChatButton: false,
      ),
    );
  }

  bool _isRemotePath(String path) {
    return path.startsWith('http://') || path.startsWith('https://');
  }

  String _formatMessageTime(DateTime timestamp) {
    return DateFormat('h:mm a').format(timestamp);
  }

  String _formatDatePill(DateTime timestamp) {
    final now = DateTime.now();
    if (_isSameDay(timestamp, now)) {
      return '${ViewConstants.today.tr()}, ${DateFormat('h:mm a').format(timestamp)}';
    }

    final yesterday = now.subtract(const Duration(days: 1));
    if (_isSameDay(timestamp, yesterday)) {
      return '${ViewConstants.yesterday.tr()}, ${DateFormat('h:mm a').format(timestamp)}';
    }

    return DateFormat('MMM d, yyyy').format(timestamp);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _initialsFromName(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return '??';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  List<_ChatEntry> _buildChatEntries(List<MessageModel> messages) {
    final entries = <_ChatEntry>[];
    for (var index = 0; index < messages.length; index++) {
      final message = messages[index];
      if (index == 0 ||
          !_isSameDay(message.createdAt, messages[index - 1].createdAt)) {
        entries.add(_ChatEntry.date(_formatDatePill(message.createdAt)));
      }
      entries.add(_ChatEntry.message(message));
    }
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final theme = themeProvider.baseTheme;
    final isDark = themeProvider.themeType == 'dark';
    final currentUserId = _currentUserId;
    final conversationName = currentUserId == null
        ? ViewConstants.unknown.tr()
        : _conversationName(currentUserId);
    final avatarUrl = currentUserId == null
        ? null
        : _conversation.otherParticipantAvatar(currentUserId);
    final bgColor = isDark ? const Color(0xFF102216) : Colors.white;
    final chatBgColor =
        isDark ? const Color(0xFF102216) : const Color(0xFFF9FAFB);
    final canSend = _messageController.text.trim().isNotEmpty &&
        !_messagesViewModel.isUploadingMedia &&
        !_isPreparingConversation;

    return ChangeNotifierProvider.value(
      value: _messagesViewModel,
      child: Consumer<MessagesViewModel>(
        builder: (context, vm, _) {
          final entries = _buildChatEntries(vm.messages);
          final reversedEntries = entries.reversed.toList(growable: false);

          return Scaffold(
            backgroundColor: bgColor,
            body: Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: CustomAppBar(
                    title: conversationName,
                    titleColor: isDark ? Colors.grey[100] : Colors.grey[900],
                    rightAction: ProfileAvatar(
                      url: avatarUrl,
                      size: 28.w,
                    ),
                    onRightTap: _openParticipantProfile,
                  ),
                ),
                Expanded(
                  child: Container(
                    color: chatBgColor,
                    child: Stack(
                      children: [
                        ListView.builder(
                          controller: _scrollController,
                          reverse: true,
                          padding: EdgeInsets.fromLTRB(
                            16.w,
                            16.h,
                            16.w,
                            16.h,
                          ),
                          itemCount: reversedEntries.length +
                              (vm.isLoadingMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (vm.isLoadingMore &&
                                index == reversedEntries.length) {
                              return Padding(
                                padding: EdgeInsets.only(top: 16.h),
                                child: Center(
                                  child: SizedBox(
                                    width: 18.w,
                                    height: 18.w,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: theme.subText,
                                    ),
                                  ),
                                ),
                              );
                            }

                            final entry = reversedEntries[index];
                            if (entry.dateLabel != null) {
                              return Padding(
                                padding: EdgeInsets.only(top: 16.h),
                                child: _DatePill(
                                  label: entry.dateLabel!,
                                  isDark: isDark,
                                ),
                              );
                            }

                            final message = entry.message!;
                            final isSentByMe = currentUserId != null &&
                                message.isSentByMe(currentUserId);
                            return Padding(
                              key: ValueKey(
                                'message_${_messageUiId(message)}',
                              ),
                              padding: EdgeInsets.only(top: 16.h),
                              child: isSentByMe
                                  ? _SentMessageTile(
                                      message: message,
                                      primaryColor: _primaryColor,
                                      timeLabel: _formatMessageTime(
                                        message.createdAt,
                                      ),
                                      statusIcon: _buildStatusIcon(
                                        message,
                                      ),
                                      onTextLongPress: () =>
                                          _handleMessageLongPress(
                                        message.content ?? '',
                                      ),
                                      mediaBuilder: _buildMessageMedia,
                                    )
                                  : _ReceivedMessageTile(
                                      message: message,
                                      isDark: isDark,
                                      timeLabel: _formatMessageTime(
                                        message.createdAt,
                                      ),
                                      avatarUrl: avatarUrl,
                                      initials: _initialsFromName(
                                        conversationName,
                                      ),
                                      onTextLongPress: () =>
                                          _handleMessageLongPress(
                                        message.content ?? '',
                                      ),
                                      mediaBuilder: _buildMessageMedia,
                                    ),
                            );
                          },
                        ),
                        if (!_isPreparingConversation &&
                            !vm.isLoading &&
                            vm.messages.isEmpty &&
                            vm.errorMessage == null)
                          _ConversationStateView(
                            message: ViewConstants.noMessagesYet.tr(),
                            textColor: theme.subText,
                          ),
                        if (!_isPreparingConversation &&
                            _conversationSetupError != null)
                          _ConversationStateView(
                            message: _conversationSetupError!,
                            textColor: theme.subText,
                            actionIcon: Icons.refresh,
                            actionColor: _primaryColor,
                            onAction: _reloadConversation,
                          ),
                        if (!_isPreparingConversation &&
                            !vm.isLoading &&
                            vm.errorMessage != null &&
                            vm.messages.isEmpty)
                          _ConversationStateView(
                            message: vm.errorMessage!,
                            textColor: theme.subText,
                            actionIcon: Icons.refresh,
                            actionColor: _primaryColor,
                            onAction: _reloadConversation,
                          ),
                      ],
                    ),
                  ),
                ),
                ActionInputTile(
                  controller: _messageController,
                  hintText: ViewConstants.typeAMessage.tr(),
                  actionText: ViewConstants.send,
                  onActionPressed: canSend ? _handleSendPressed : null,
                  onAttachmentPressed:
                      vm.isUploadingMedia || _isPreparingConversation
                          ? null
                          : _handleAttachmentTap,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusIcon(MessageModel message) {
    final isRead = message.messageStatus == MessageStatus.read.value;
    return Icon(
      isRead ? Icons.done_all : Icons.done,
      size: 14.d,
      color: isRead ? _primaryColor : Colors.grey[400],
    );
  }

  Widget _buildMessageMedia(MessageMedia media) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final normalizedUrl = media.url.trim();
        final borderRadius = BorderRadius.circular(12.d);
        final imageReference = _extractStorageReference(normalizedUrl);
        final storageBucket = _resolveStorageBucket(normalizedUrl);
        final localPreviewPath = media.localPreviewPath;
        final displayHeight = _resolveMessageMediaHeight(
          media: media,
          availableWidth: constraints.maxWidth,
        );
        final placeholderHeight = displayHeight ?? 200.h;
        final maxBubbleHeight = 300.h;
        final previewFile =
            localPreviewPath == null || localPreviewPath.trim().isEmpty
                ? null
                : File(localPreviewPath);

        Widget buildFrame(Widget child) {
          return ClipRRect(
            borderRadius: borderRadius,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: double.infinity,
                maxHeight: maxBubbleHeight,
              ),
              child: child,
            ),
          );
        }

        if (!_isRemotePath(normalizedUrl)) {
          final file = File(normalizedUrl);
          if (file.existsSync()) {
            return buildFrame(
              Image.file(
                file,
                width: double.infinity,
                height: displayHeight,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _MessageImagePlaceholder(
                    width: double.infinity,
                    height: placeholderHeight,
                  );
                },
              ),
            );
          }
        }

        Widget imageWidget;
        if (imageReference != null) {
          imageWidget = buildFrame(
            SupabaseImage(
              key: Key(imageReference),
              imageReference: imageReference,
              bucket: storageBucket,
              width: double.infinity,
              height: displayHeight,
              fit: BoxFit.cover,
              placeholder: previewFile != null && previewFile.existsSync()
                  ? Image.file(
                      previewFile,
                      width: double.infinity,
                      height: displayHeight,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return _MessageImagePlaceholder(
                          width: double.infinity,
                          height: placeholderHeight,
                        );
                      },
                    )
                  : _MessageImagePlaceholder(
                      width: double.infinity,
                      height: placeholderHeight,
                    ),
              errorWidget: _MessageImagePlaceholder(
                width: double.infinity,
                height: placeholderHeight,
              ),
            ),
          );
        } else {
          imageWidget = buildFrame(
            Image.network(
              normalizedUrl,
              width: double.infinity,
              height: displayHeight,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return _MessageImagePlaceholder(
                  width: double.infinity,
                  height: placeholderHeight,
                );
              },
            ),
          );
        }

        if (imageReference == null) {
          return imageWidget;
        }

        return GestureDetector(
          onTap: () {
            AppRouter.push(
              context,
              ImageViewerScreen(
                imageReference: imageReference,
                bucket: storageBucket,
              ),
              transition: RouteTransition.fade,
            );
          },
          child: Hero(
            tag: 'image_$imageReference',
            child: imageWidget,
          ),
        );
      },
    );
  }

  double? _resolveMessageMediaHeight({
    required MessageMedia media,
    required double availableWidth,
  }) {
    if (!availableWidth.isFinite ||
        media.width == null ||
        media.height == null ||
        media.width! <= 0 ||
        media.height! <= 0) {
      return null;
    }

    final aspectRatio = media.width! / media.height!;
    if (aspectRatio <= 0) {
      return null;
    }

    final height = availableWidth / aspectRatio;
    return height > 300.h ? 300.h : height;
  }

  String? _extractStorageReference(String mediaUrl) {
    if (mediaUrl.isEmpty) {
      return null;
    }

    if (!_isRemotePath(mediaUrl)) {
      return mediaUrl;
    }

    final uri = Uri.tryParse(mediaUrl);
    if (uri == null) {
      return null;
    }

    final pathSegments = uri.pathSegments;
    for (final bucket in [
      AppConstants.chatStorageBucket,
      AppConstants.communityStorageBucket,
    ]) {
      final bucketIndex = pathSegments.indexOf(bucket);
      if (bucketIndex == -1 || bucketIndex >= pathSegments.length - 1) {
        continue;
      }

      return Uri.decodeComponent(
        pathSegments.skip(bucketIndex + 1).join('/'),
      );
    }

    return null;
  }

  String _resolveStorageBucket(String mediaUrl) {
    if (!_isRemotePath(mediaUrl)) {
      return RegExp(r'^\d+/').hasMatch(mediaUrl) ||
              mediaUrl.startsWith('${AppConstants.chatStorageBucket}/')
          ? AppConstants.chatStorageBucket
          : AppConstants.communityStorageBucket;
    }

    final uri = Uri.tryParse(mediaUrl);
    if (uri == null) {
      return AppConstants.communityStorageBucket;
    }

    return uri.pathSegments.contains(AppConstants.chatStorageBucket)
        ? AppConstants.chatStorageBucket
        : AppConstants.communityStorageBucket;
  }
}

class _DatePill extends StatelessWidget {
  const _DatePill({
    required this.label,
    required this.isDark,
  });

  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1F2937) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(16.d),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.f,
            fontWeight: FontWeight.w600,
            color: Colors.grey[400],
          ),
        ),
      ),
    );
  }
}

class _ReceivedMessageTile extends StatelessWidget {
  const _ReceivedMessageTile({
    required this.message,
    required this.isDark,
    required this.timeLabel,
    required this.initials,
    required this.onTextLongPress,
    required this.mediaBuilder,
    this.avatarUrl,
  });

  final MessageModel message;
  final bool isDark;
  final String timeLabel;
  final String initials;
  final String? avatarUrl;
  final VoidCallback onTextLongPress;
  final Widget Function(MessageMedia media) mediaBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final hasMedia = message.media != null;
    final hasText = message.content?.trim().isNotEmpty == true;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _MessageAvatar(
          avatarUrl: avatarUrl,
          initials: initials,
        ),
        SizedBox(width: 12.w),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(hasMedia ? 4.w : 14.w),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1F2937) : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16.d),
                    topRight: Radius.circular(16.d),
                    bottomRight: Radius.circular(16.d),
                    bottomLeft: Radius.circular(4.d),
                  ),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF374151)
                        : const Color(0xFFF3F4F6),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasMedia) mediaBuilder(message.media!),
                    if (hasMedia && hasText) SizedBox(height: 10.h),
                    if (hasText)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onLongPress: onTextLongPress,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: hasMedia ? 10.w : 0,
                            vertical: hasMedia ? 6.h : 0,
                          ),
                          child: LinkRichText(
                            text: message.content!.trim(),
                            theme: theme,
                            style: TextStyle(
                              fontSize: 15.f,
                              fontWeight: FontWeight.w500,
                              color:
                                  isDark ? Colors.grey[200] : Colors.grey[800],
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 4.h),
              Padding(
                padding: EdgeInsets.only(left: 4.w),
                child: Text(
                  timeLabel,
                  style: TextStyle(
                    fontSize: 10.f,
                    color: Colors.grey[400],
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 48.w),
      ],
    );
  }
}

class _SentMessageTile extends StatelessWidget {
  const _SentMessageTile({
    required this.message,
    required this.primaryColor,
    required this.timeLabel,
    required this.statusIcon,
    required this.onTextLongPress,
    required this.mediaBuilder,
  });

  final MessageModel message;
  final Color primaryColor;
  final String timeLabel;
  final Widget statusIcon;
  final VoidCallback onTextLongPress;
  final Widget Function(MessageMedia media) mediaBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final hasMedia = message.media != null;
    final hasText = message.content?.trim().isNotEmpty == true;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(width: 48.w),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: EdgeInsets.all(hasMedia ? 4.w : 14.w),
                decoration: BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16.d),
                    topRight: Radius.circular(16.d),
                    bottomLeft: Radius.circular(16.d),
                    bottomRight: Radius.circular(4.d),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (hasMedia) mediaBuilder(message.media!),
                    if (hasMedia && hasText) SizedBox(height: 10.h),
                    if (hasText)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onLongPress: onTextLongPress,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: hasMedia ? 10.w : 0,
                            vertical: hasMedia ? 6.h : 0,
                          ),
                          child: LinkRichText(
                            text: message.content!.trim(),
                            theme: theme,
                            style: TextStyle(
                              fontSize: 15.f,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 4.h),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    timeLabel,
                    style: TextStyle(
                      fontSize: 10.f,
                      color: Colors.grey[400],
                    ),
                  ),
                  SizedBox(width: 4.w),
                  statusIcon,
                  SizedBox(width: 4.w),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MessageAvatar extends StatelessWidget {
  const _MessageAvatar({
    required this.initials,
    this.avatarUrl,
  });

  final String initials;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32.w,
      height: 32.w,
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.orange[100],
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 2,
          ),
        ],
      ),
      child: avatarUrl != null && avatarUrl!.trim().isNotEmpty
          ? Image.network(
              avatarUrl!,
              fit: BoxFit.cover,
              width: 32.w,
              height: 32.w,
              errorBuilder: (_, __, ___) => _fallback(),
            )
          : _fallback(),
    );
  }

  Widget _fallback() {
    return Text(
      initials,
      style: TextStyle(
        color: Colors.orange[600],
        fontSize: 12.f,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _MessageImagePlaceholder extends StatelessWidget {
  const _MessageImagePlaceholder({
    required this.width,
    required this.height,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: Colors.transparent,
      alignment: Alignment.center,
      child: const Icon(Icons.image, color: Colors.grey),
    );
  }
}

class _ConversationStateView extends StatelessWidget {
  const _ConversationStateView({
    required this.message,
    required this.textColor,
    this.actionIcon,
    this.actionColor,
    this.onAction,
  });

  final String message;
  final Color textColor;
  final IconData? actionIcon;
  final Color? actionColor;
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
                color: textColor,
              ),
            ),
            if (actionIcon != null && onAction != null) ...[
              SizedBox(height: AppConstants.gap16Px.h),
              GestureDetector(
                onTap: onAction,
                child: Icon(
                  actionIcon,
                  size: 32.d,
                  color: actionColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChatEntry {
  const _ChatEntry._({
    this.dateLabel,
    this.message,
  });

  const _ChatEntry.date(String label) : this._(dateLabel: label);

  const _ChatEntry.message(MessageModel value) : this._(message: value);

  final String? dateLabel;
  final MessageModel? message;
}
