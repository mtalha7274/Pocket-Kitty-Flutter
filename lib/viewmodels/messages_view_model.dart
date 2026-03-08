import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/view_constants.dart';
import '../core/resources/data_state.dart';
import '../data/repositories/remote/chat_repository_remote.dart';
import '../data/repositories/remote/storage/storage_repository.dart';
import '../main.dart';
import '../models/message_model.dart';
import '../services/chat_polling_service.dart';
import 'auth_view_model.dart';

class MessagesViewModel extends ChangeNotifier {
  final ChatRepositoryRemote _chatRepositoryRemote;
  final StorageRepository _storageRepository;
  final ChatPollingService _chatPollingService;

  List<MessageModel> _messages = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isUploadingMedia = false;
  bool _hasMore = true;
  String? _errorMessage;
  int? _conversationId;
  int _temporaryMessageId = -1;

  static const int _pageSize = 20;

  MessagesViewModel(
    this._chatRepositoryRemote,
    this._storageRepository,
    this._chatPollingService,
  );

  List<MessageModel> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isUploadingMedia => _isUploadingMedia;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;
  int? get conversationId => _conversationId;

  Future<void> loadMessages(int conversationId) async {
    if (_isLoading) return;

    stopPolling();
    _conversationId = conversationId;
    _isLoading = true;
    _messages = [];
    _hasMore = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _chatRepositoryRemote.getMessages(
      conversationId: conversationId,
      limit: _pageSize,
      cursor: null,
    );

    if (result is DataSuccess) {
      final fetchedMessages = result.data ?? [];
      _messages = fetchedMessages.reversed.toList();
      _hasMore = fetchedMessages.length == _pageSize;
      startPolling();
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isLoading = false;
    notifyListeners();
  }

  void startPolling() {
    final activeConversationId = _conversationId;
    if (activeConversationId == null) {
      return;
    }

    _chatPollingService.startMessagePolling(
      conversationId: activeConversationId,
      sinceMessageId: _latestServerMessageId,
      onNewMessages: onNewMessagesReceived,
    );
  }

  void stopPolling() {
    _chatPollingService.stopMessagePolling();
  }

  Future<void> loadOlderMessages() async {
    final activeConversationId = _conversationId;
    if (_isLoadingMore ||
        !_hasMore ||
        activeConversationId == null ||
        _messages.isEmpty) {
      return;
    }

    _isLoadingMore = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _chatRepositoryRemote.getMessages(
      conversationId: activeConversationId,
      limit: _pageSize,
      cursor: _messages.first.id,
    );

    if (result is DataSuccess) {
      final olderMessages = (result.data ?? []).reversed.toList();
      final existingIds = _messages.map((message) => message.id).toSet();
      final uniqueOlderMessages = olderMessages
          .where((message) => !existingIds.contains(message.id))
          .toList();
      _messages = [...uniqueOlderMessages, ..._messages];
      _hasMore = olderMessages.length == _pageSize;
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isLoadingMore = false;
    notifyListeners();
  }

  Future<MessageModel?> sendMessage({
    required int senderId,
    String? content,
    String? mediaUrl,
  }) async {
    final activeConversationId = _conversationId;
    final normalizedContent = _normalizeNullableText(content);
    final normalizedMediaUrl = _normalizeNullableText(mediaUrl);

    if (activeConversationId == null) {
      _errorMessage = ViewConstants.somethingWentWrong;
      notifyListeners();
      return null;
    }

    if (normalizedContent == null && normalizedMediaUrl == null) {
      return null;
    }

    _errorMessage = null;
    final optimisticMessage = MessageModel(
      id: _temporaryMessageId--,
      conversationId: activeConversationId,
      senderId: senderId,
      content: normalizedContent,
      mediaUrl: normalizedMediaUrl,
      messageStatus: AppConstants.unreadMessageStatus,
      createdAt: DateTime.now(),
      uiId: 'local_text_${DateTime.now().microsecondsSinceEpoch}',
    );

    _messages.add(optimisticMessage);
    notifyListeners();

    return _completeMessageSend(
      optimisticMessage: optimisticMessage,
      conversationId: activeConversationId,
      senderId: senderId,
      content: normalizedContent,
      mediaUrl: normalizedMediaUrl,
    );
  }

  Future<MessageModel?> sendImageMessage({
    required int senderId,
    required String filePath,
  }) async {
    final activeConversationId = _conversationId;
    if (activeConversationId == null) {
      _errorMessage = ViewConstants.somethingWentWrong;
      notifyListeners();
      return null;
    }

    final file = File(filePath);
    if (!await file.exists()) {
      _errorMessage = ViewConstants.somethingWentWrong;
      notifyListeners();
      return null;
    }

    _errorMessage = null;
    _isUploadingMedia = true;
    final optimisticMessage = MessageModel(
      id: _temporaryMessageId--,
      conversationId: activeConversationId,
      senderId: senderId,
      mediaUrl: filePath,
      messageStatus: AppConstants.unreadMessageStatus,
      createdAt: DateTime.now(),
      uiId: 'local_media_${DateTime.now().microsecondsSinceEpoch}',
    );

    _messages.add(optimisticMessage);
    notifyListeners();

    final storagePath = _buildStoragePath(
      conversationId: activeConversationId,
      sourcePath: filePath,
    );
    final uploadResult = await _storageRepository.uploadImage(
      bucket: AppConstants.communityStorageBucket,
      filePath: storagePath,
      file: file,
      contentType: _resolveImageContentType(filePath),
    );

    if (uploadResult is DataFailed || uploadResult.data == null) {
      _removeOptimisticMessage(optimisticMessage.id);
      _isUploadingMedia = false;
      _errorMessage = uploadResult.error ?? ViewConstants.somethingWentWrong;
      notifyListeners();
      return null;
    }

    return _completeMessageSend(
      optimisticMessage: optimisticMessage,
      conversationId: activeConversationId,
      senderId: senderId,
      mediaUrl: uploadResult.data,
      uploadedFilePath: uploadResult.data,
      resetUploadingMedia: true,
    );
  }

  Future<MessageModel?> _completeMessageSend({
    required MessageModel optimisticMessage,
    required int conversationId,
    required int senderId,
    String? content,
    String? mediaUrl,
    String? uploadedFilePath,
    bool resetUploadingMedia = false,
  }) async {
    final result = await _chatRepositoryRemote.sendMessage(
      conversationId: conversationId,
      senderId: senderId,
      content: content,
      mediaUrl: mediaUrl,
    );

    final optimisticIndex =
        _messages.indexWhere((message) => message.id == optimisticMessage.id);

    if (result is DataSuccess && result.data != null) {
      final resolvedMessage =
          result.data!.copyWith(uiId: optimisticMessage.uiId);
      if (optimisticIndex != -1) {
        _messages[optimisticIndex] = resolvedMessage;
      } else {
        _messages.add(resolvedMessage);
      }
      if (resetUploadingMedia) {
        _isUploadingMedia = false;
      }
      notifyListeners();
      return resolvedMessage;
    }

    if (optimisticIndex != -1) {
      _messages.removeAt(optimisticIndex);
    }
    if (uploadedFilePath != null) {
      await _storageRepository.deleteImage(
        bucket: AppConstants.communityStorageBucket,
        filePath: uploadedFilePath,
      );
    }
    if (resetUploadingMedia) {
      _isUploadingMedia = false;
    }
    if (result is DataFailed) {
      _errorMessage = result.error;
    }
    notifyListeners();
    return null;
  }

  Future<void> onNewMessagesReceived(List<MessageModel> newMessages) async {
    final activeConversationId = _conversationId;
    if (activeConversationId == null || newMessages.isEmpty) {
      return;
    }

    var hasChanges = false;
    for (final message in newMessages) {
      if (message.conversationId != activeConversationId) {
        continue;
      }

      final existingIndex = _messages
          .indexWhere((existingMessage) => existingMessage.id == message.id);
      if (existingIndex != -1) {
        _messages[existingIndex] = message;
        hasChanges = true;
      } else {
        _messages.add(message);
        hasChanges = true;
      }
    }

    if (hasChanges) {
      notifyListeners();
    }

    final currentUserId =
        navigatorKey.currentContext?.read<AuthViewModel>().appUser?.id;
    if (currentUserId != null) {
      await markAsRead(currentUserId, silent: true);
    }
  }

  Future<bool> markAsRead(
    int currentUserId, {
    bool silent = false,
  }) async {
    final activeConversationId = _conversationId;
    if (activeConversationId == null) return false;

    final result = await _chatRepositoryRemote.markMessagesAsRead(
      conversationId: activeConversationId,
      currentUserId: currentUserId,
    );

    if (result is DataSuccess) {
      bool hasChanges = false;
      _messages = _messages.map((message) {
        if (!message.isSentByMe(currentUserId) && !message.isRead) {
          hasChanges = true;
          return message.copyWith(
            messageStatus: AppConstants.readMessageStatus,
          );
        }
        return message;
      }).toList();
      if (hasChanges) {
        notifyListeners();
      }
      return true;
    } else if (result is DataFailed) {
      if (!silent) {
        _errorMessage = result.error;
        notifyListeners();
      }
    }
    return false;
  }

  void clearState({bool notify = true}) {
    stopPolling();
    _messages = [];
    _isLoading = false;
    _isLoadingMore = false;
    _isUploadingMedia = false;
    _hasMore = true;
    _errorMessage = null;
    _conversationId = null;
    _temporaryMessageId = -1;
    if (notify) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }

  String? _normalizeNullableText(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  void _removeOptimisticMessage(int messageId) {
    _messages.removeWhere((message) => message.id == messageId);
  }

  int get _latestServerMessageId {
    for (var index = _messages.length - 1; index >= 0; index--) {
      final messageId = _messages[index].id;
      if (messageId > 0) {
        return messageId;
      }
    }

    return 0;
  }

  String _buildStoragePath({
    required int conversationId,
    required String sourcePath,
  }) {
    final extension = path.extension(sourcePath).toLowerCase();
    final normalizedExtension = extension.isEmpty ? '.jpg' : extension;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${AppConstants.messagesTable}/$conversationId/${timestamp}_$timestamp$normalizedExtension';
  }

  String _resolveImageContentType(String filePath) {
    switch (path.extension(filePath).toLowerCase()) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.gif':
        return 'image/gif';
      case '.webp':
        return 'image/webp';
      case '.heic':
        return 'image/heic';
      case '.heif':
        return 'image/heif';
      default:
        return 'image/jpeg';
    }
  }
}
