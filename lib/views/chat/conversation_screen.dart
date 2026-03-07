import 'dart:io';

import 'package:flyer_chat_image_message/flyer_chat_image_message.dart';
import 'package:flyer_chat_text_message/flyer_chat_text_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart' as core;
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:pet_assistant/config/router/app_router.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/extensions/double.dart';
import 'package:pet_assistant/core/extensions/int.dart';
import 'package:pet_assistant/viewmodels/providers/theme_provider.dart';

class ChatConversationScreen extends StatefulWidget {
  const ChatConversationScreen({
    super.key,
    required this.chatName,
    required this.chatInitials,
    this.chatAvatarUrl,
  });

  final String chatName;
  final String chatInitials;
  final String? chatAvatarUrl;

  @override
  State<ChatConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ChatConversationScreen> {
  static const core.UserID _currentUserId = 'me';
  static const core.UserID _otherUserId = 'other';

  final ImagePicker _imagePicker = ImagePicker();

  late final core.InMemoryChatController _chatController;
  late final Map<core.UserID, core.User> _users;

  int _messageIdCounter = 0;

  @override
  void initState() {
    super.initState();

    _users = {
      _currentUserId: const core.User(id: _currentUserId, name: 'You'),
      _otherUserId: core.User(
        id: _otherUserId,
        name: widget.chatName,
        imageSource: widget.chatAvatarUrl,
      ),
    };

    _chatController = core.InMemoryChatController(messages: _seedMessages());
  }

  @override
  void dispose() {
    _chatController.dispose();
    super.dispose();
  }

  List<core.Message> _seedMessages() {
    final now = DateTime.now();

    return [
      core.Message.text(
        id: 'seed_text_1',
        authorId: _otherUserId,
        text: 'Hi! I just wanted to check on Max today.',
        createdAt: now.subtract(const Duration(minutes: 16)),
        status: core.MessageStatus.seen,
      ),
      core.Message.text(
        id: 'seed_text_2',
        authorId: _currentUserId,
        text: 'He is doing great and eating well.',
        createdAt: now.subtract(const Duration(minutes: 12)),
        status: core.MessageStatus.seen,
      ),
      core.Message.image(
        id: 'seed_image_1',
        authorId: _otherUserId,
        source:
            'https://images.unsplash.com/photo-1511044568932-338cba0ad803?w=900',
        createdAt: now.subtract(const Duration(minutes: 10)),
        status: core.MessageStatus.delivered,
      ),
      core.Message.text(
        id: 'seed_text_3',
        authorId: _otherUserId,
        text: 'Look at this one 📸',
        createdAt: now.subtract(const Duration(minutes: 9)),
        status: core.MessageStatus.delivered,
      ),
    ];
  }

  Future<core.User?> _resolveUser(core.UserID id) async => _users[id];

  void _handleMessageSend(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    _chatController.insertMessage(
      core.Message.text(
        id: _nextMessageId(),
        authorId: _currentUserId,
        text: trimmed,
        createdAt: DateTime.now(),
        status: core.MessageStatus.sent,
      ),
    );
  }

  void _handleAttachmentTap() async {
    final pickedFile = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (pickedFile == null) return;

    final imageFile = File(pickedFile.path);
    final fileSize = await imageFile.length();

    await _chatController.insertMessage(
      core.Message.image(
        id: _nextMessageId(),
        authorId: _currentUserId,
        source: pickedFile.path,
        size: fileSize,
        createdAt: DateTime.now(),
        status: core.MessageStatus.sent,
      ),
    );
  }

  String _nextMessageId() {
    _messageIdCounter += 1;
    return '${DateTime.now().microsecondsSinceEpoch}_$_messageIdCounter';
  }

  ImageProvider? _resolveImageProvider(String source) {
    final isRemote =
        source.startsWith('http://') || source.startsWith('https://');

    if (isRemote) return null;
    return FileImage(File(source));
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final isDark = theme.background.computeLuminance() < 0.5;

    final chatTheme = core.ChatTheme(
      colors: core.ChatColors(
        primary: theme.primary,
        onPrimary: theme.onPrimary,
        surface: isDark ? theme.background : theme.surface,
        onSurface: theme.primaryText,
        surfaceContainerLow:
            isDark ? const Color(0xFF15281E) : const Color(0xFFF8FAFC),
        surfaceContainer:
            isDark ? const Color(0xFF1D3327) : const Color(0xFFF1F5F9),
        surfaceContainerHigh:
            isDark ? const Color(0xFF2A4033) : const Color(0xFFE2E8F0),
      ),
      typography: core.ChatTypography.standard(fontFamily: 'Inter').copyWith(
        bodyMedium: TextStyle(
          fontSize: AppConstants.font16Px.f,
          fontWeight: FontWeight.w500,
        ),
        labelSmall: TextStyle(
          fontSize: AppConstants.font12Px.f,
          fontWeight: FontWeight.w500,
        ),
      ),
      shape: BorderRadius.circular(AppConstants.radius16Px.w),
    );

    return Scaffold(
      backgroundColor: chatTheme.colors.surface,
      body: SafeArea(
        child: Column(
          children: [
            _ConversationHeader(
              name: widget.chatName,
              initials: widget.chatInitials,
              avatarUrl: widget.chatAvatarUrl,
            ),
            Expanded(
              child: Chat(
                currentUserId: _currentUserId,
                resolveUser: _resolveUser,
                chatController: _chatController,
                onMessageSend: _handleMessageSend,
                onAttachmentTap: _handleAttachmentTap,
                theme: chatTheme,
                builders: core.Builders(
                  chatAnimatedListBuilder: (context, itemBuilder) {
                    return ChatAnimatedListReversed(itemBuilder: itemBuilder);
                  },
                  textMessageBuilder: (
                    context,
                    message,
                    index, {
                    required isSentByMe,
                    groupStatus,
                  }) {
                    return FlyerChatTextMessage(
                      message: message,
                      index: index,
                      sentBackgroundColor: chatTheme.colors.primary,
                      receivedBackgroundColor:
                          chatTheme.colors.surfaceContainer,
                      sentTextStyle: TextStyle(
                        color: chatTheme.colors.onPrimary,
                        fontSize: AppConstants.font14Px.f,
                        fontWeight: FontWeight.w500,
                      ),
                      receivedTextStyle: TextStyle(
                        color: chatTheme.colors.onSurface,
                        fontSize: AppConstants.font14Px.f,
                        fontWeight: FontWeight.w500,
                      ),
                    );
                  },
                  imageMessageBuilder: (
                    context,
                    message,
                    index, {
                    required isSentByMe,
                    groupStatus,
                  }) {
                    return FlyerChatImageMessage(
                      message: message,
                      index: index,
                      customImageProvider:
                          _resolveImageProvider(message.source),
                    );
                  },
                  composerBuilder: (context) {
                    return Composer(
                      attachmentIcon: const Icon(Icons.image_outlined),
                      sendIcon: const Icon(Icons.send_rounded),
                      sendButtonVisibilityMode: SendButtonVisibilityMode.hidden,
                      hintText: 'Type a message',
                      backgroundColor: chatTheme.colors.surfaceContainerLow,
                      inputFillColor: chatTheme.colors.surfaceContainerHigh,
                      hintColor: theme.subText,
                      textColor: chatTheme.colors.onSurface,
                      attachmentIconColor: theme.subText,
                      sendIconColor: theme.primary,
                      emptyFieldSendIconColor: theme.subText,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversationHeader extends StatelessWidget {
  const _ConversationHeader({
    required this.name,
    required this.initials,
    this.avatarUrl,
  });

  final String name;
  final String initials;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;
    final isDark = theme.background.computeLuminance() < 0.5;

    return Container(
      height: 44.h,
      padding: EdgeInsets.symmetric(horizontal: AppConstants.gap16Px.w),
      decoration: BoxDecoration(
        color: isDark ? theme.background : theme.surface,
        border: Border(
            bottom:
                BorderSide(color: theme.dividerColor.withValues(alpha: 0.35))),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => AppRouter.pop(context),
            child: Icon(
              Icons.arrow_back_ios_new,
              size: 20.d,
              color: theme.primaryText,
            ),
          ),
          SizedBox(width: AppConstants.gap12Px.w),
          _HeaderAvatar(
            avatarUrl: avatarUrl,
            initials: initials,
          ),
          SizedBox(width: AppConstants.gap10Px.w),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.primaryText,
                fontSize: AppConstants.font16Px.f,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderAvatar extends StatelessWidget {
  const _HeaderAvatar({
    required this.initials,
    this.avatarUrl,
  });

  final String initials;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          avatarUrl!,
          width: 24.w,
          height: 24.w,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(context),
        ),
      );
    }

    return _fallback(context);
  }

  Widget _fallback(BuildContext context) {
    final theme = context.watch<ThemeProvider>().baseTheme;

    return Container(
      width: 34.w,
      height: 34.w,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.primary.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: theme.primary,
          fontSize: AppConstants.font12Px.f,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
