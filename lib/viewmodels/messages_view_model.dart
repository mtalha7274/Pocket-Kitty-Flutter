import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/view_constants.dart';
import '../core/utils/enums.dart';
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
  }) async {
    final activeConversationId = _conversationId;
    final normalizedContent = _normalizeNullableText(content);

    if (activeConversationId == null) {
      _errorMessage = ViewConstants.somethingWentWrong;
      notifyListeners();
      return null;
    }

    if (normalizedContent == null) {
      return null;
    }

    _errorMessage = null;
    final optimisticMessage = MessageModel(
      id: _temporaryMessageId--,
      conversationId: activeConversationId,
      senderId: senderId,
      content: normalizedContent,
      messageStatus: MessageStatus.unread.value,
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
    );
  }

  MessageModel? createPendingImageMessage({
    required int senderId,
    required String previewFilePath,
  }) {
    final activeConversationId = _conversationId;
    final normalizedPreviewPath = previewFilePath.trim();

    if (activeConversationId == null || normalizedPreviewPath.isEmpty) {
      _errorMessage = ViewConstants.somethingWentWrong;
      notifyListeners();
      return null;
    }

    _errorMessage = null;
    final optimisticMessage = _createOptimisticImageMessage(
      conversationId: activeConversationId,
      senderId: senderId,
      previewFilePath: normalizedPreviewPath,
    );

    _messages.add(optimisticMessage);
    notifyListeners();
    return optimisticMessage;
  }

  Future<MessageModel?> sendImageMessage({
    required int senderId,
    required String filePath,
    int? optimisticMessageId,
    String? previewFilePath,
  }) async {
    final activeConversationId = _conversationId;
    if (activeConversationId == null) {
      _errorMessage = ViewConstants.somethingWentWrong;
      notifyListeners();
      return null;
    }

    final file = File(filePath);
    if (!await file.exists()) {
      if (optimisticMessageId != null) {
        _markMessageSendFailed(optimisticMessageId);
      }
      _errorMessage = ViewConstants.somethingWentWrong;
      notifyListeners();
      return null;
    }

    _errorMessage = null;
    _isUploadingMedia = true;
    final optimisticMessage = _resolveOptimisticImageMessage(
      conversationId: activeConversationId,
      senderId: senderId,
      uploadFilePath: filePath,
      optimisticMessageId: optimisticMessageId,
      previewFilePath: previewFilePath,
    );
    notifyListeners();

    final preparedMedia = await _buildMessageMedia(filePath);

    final storagePath = _buildStoragePath(
      conversationId: activeConversationId,
      sourcePath: filePath,
    );
    final uploadResult = await _storageRepository.uploadImage(
      bucket: AppConstants.chatStorageBucket,
      filePath: storagePath,
      file: file,
      contentType: _resolveImageContentType(filePath),
    );

    if (uploadResult is DataFailed || uploadResult.data == null) {
      final failIndex =
          _messages.indexWhere((m) => m.id == optimisticMessage.id);
      if (failIndex != -1) {
        _messages[failIndex] = optimisticMessage.copyWith(sendFailed: true);
      }
      _isUploadingMedia = false;
      _errorMessage = uploadResult.error ?? ViewConstants.somethingWentWrong;
      notifyListeners();
      return null;
    }

    return _completeMessageSend(
      optimisticMessage: optimisticMessage,
      conversationId: activeConversationId,
      senderId: senderId,
      media: preparedMedia.copyWith(
        url: uploadResult.data!,
        storage: AppConstants.mediaStorageR2,
      ),
      uploadedFilePath: uploadResult.data,
      resetUploadingMedia: true,
    );
  }

  Future<MessageModel?> _completeMessageSend({
    required MessageModel optimisticMessage,
    required int conversationId,
    required int senderId,
    String? content,
    MessageMedia? media,
    String? uploadedFilePath,
    bool resetUploadingMedia = false,
  }) async {
    final result = await _chatRepositoryRemote.sendMessage(
      conversationId: conversationId,
      senderId: senderId,
      content: content,
      media: media,
    );

    final optimisticIndex =
        _messages.indexWhere((message) => message.id == optimisticMessage.id);

    if (result is DataSuccess && result.data != null) {
      final resolvedMessage = _preserveOptimisticUiState(
        resolvedMessage: result.data!,
        optimisticMessage: optimisticMessage,
      ).copyWith(uiId: optimisticMessage.uiId);
      _mergeResolvedMessage(
        resolvedMessage: resolvedMessage,
        optimisticMessageId: optimisticMessage.id,
        optimisticIndex: optimisticIndex,
      );
      if (resetUploadingMedia) {
        _isUploadingMedia = false;
      }
      notifyListeners();
      return resolvedMessage;
    }

    if (optimisticIndex != -1) {
      _messages[optimisticIndex] = optimisticMessage.copyWith(sendFailed: true);
    }
    if (uploadedFilePath != null) {
      await _storageRepository.deleteImage(
        bucket: AppConstants.chatStorageBucket,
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
        _messages[existingIndex] = _preserveOptimisticUiState(
          resolvedMessage: message,
          optimisticMessage: _messages[existingIndex],
        );
        hasChanges = true;
      } else {
        final matchingOptimisticIndex =
            _findMatchingOptimisticMediaIndex(message);
        if (matchingOptimisticIndex != -1) {
          _messages[matchingOptimisticIndex] = _preserveOptimisticUiState(
            resolvedMessage: message,
            optimisticMessage: _messages[matchingOptimisticIndex],
          ).copyWith(
            uiId: _messages[matchingOptimisticIndex].uiId,
          );
          _removeDuplicateMessagesById(
            message.id,
            keepIndex: matchingOptimisticIndex,
          );
          hasChanges = true;
          continue;
        }

        final matchingOptimisticTextIndex =
            _findMatchingOptimisticTextIndex(message);
        if (matchingOptimisticTextIndex != -1) {
          _messages[matchingOptimisticTextIndex] = _preserveOptimisticUiState(
            resolvedMessage: message,
            optimisticMessage: _messages[matchingOptimisticTextIndex],
          ).copyWith(
            uiId: _messages[matchingOptimisticTextIndex].uiId,
          );
          _removeDuplicateMessagesById(
            message.id,
            keepIndex: matchingOptimisticTextIndex,
          );
          hasChanges = true;
          continue;
        }

        _messages.add(message);
        hasChanges = true;
      }
      _removeDuplicateMessagesById(message.id);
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
    );

    if (result is DataSuccess) {
      bool hasChanges = false;
      _messages = _messages.map((message) {
        if (!message.isSentByMe(currentUserId) && !message.isRead) {
          hasChanges = true;
          return message.copyWith(
            messageStatus: MessageStatus.read.value,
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

  void _markMessageSendFailed(int messageId) {
    final messageIndex =
        _messages.indexWhere((message) => message.id == messageId);
    if (messageIndex == -1) {
      return;
    }

    _messages[messageIndex] = _messages[messageIndex].copyWith(
      sendFailed: true,
    );
  }

  void _removeOptimisticMessage(int messageId) {
    _messages.removeWhere((message) => message.id == messageId);
  }

  void _mergeResolvedMessage({
    required MessageModel resolvedMessage,
    required int optimisticMessageId,
    required int optimisticIndex,
  }) {
    final existingResolvedIndex = _messages.indexWhere(
      (message) => message.id == resolvedMessage.id,
    );

    if (optimisticIndex != -1) {
      _messages[optimisticIndex] = resolvedMessage;
      _removeDuplicateMessagesById(
        resolvedMessage.id,
        keepIndex: optimisticIndex,
      );
      return;
    }

    if (existingResolvedIndex != -1) {
      _messages[existingResolvedIndex] = resolvedMessage;
      _removeOptimisticMessage(optimisticMessageId);
      _removeDuplicateMessagesById(
        resolvedMessage.id,
        keepIndex: existingResolvedIndex,
      );
      return;
    }

    _removeOptimisticMessage(optimisticMessageId);
    _messages.add(resolvedMessage);
    _removeDuplicateMessagesById(
      resolvedMessage.id,
      keepIndex: _messages.length - 1,
    );
  }

  void _removeDuplicateMessagesById(int messageId, {int? keepIndex}) {
    if (messageId <= 0) {
      return;
    }

    final dedupedMessages = <MessageModel>[];
    var preservedOccurrence = false;

    for (var index = 0; index < _messages.length; index++) {
      final message = _messages[index];
      if (message.id != messageId) {
        dedupedMessages.add(message);
        continue;
      }

      final shouldPreserve =
          keepIndex != null ? index == keepIndex : !preservedOccurrence;

      if (shouldPreserve) {
        dedupedMessages.add(message);
        preservedOccurrence = true;
      }
    }

    _messages = dedupedMessages;
  }

  Future<MessageMedia> _buildMessageMedia(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return MessageMedia(
        url: filePath,
        localPreviewPath: filePath,
      );
    }

    try {
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final media = MessageMedia(
        url: filePath,
        width: frame.image.width,
        height: frame.image.height,
        localPreviewPath: filePath,
      );
      frame.image.dispose();
      codec.dispose();
      return media;
    } catch (_) {
      return MessageMedia(
        url: filePath,
        localPreviewPath: filePath,
      );
    }
  }

  MessageModel _createOptimisticImageMessage({
    required int conversationId,
    required int senderId,
    required String previewFilePath,
  }) {
    return MessageModel(
      id: _temporaryMessageId--,
      conversationId: conversationId,
      senderId: senderId,
      media: MessageMedia(
        url: previewFilePath,
        localPreviewPath: previewFilePath,
      ),
      messageStatus: MessageStatus.unread.value,
      createdAt: DateTime.now(),
      uiId: 'local_media_${DateTime.now().microsecondsSinceEpoch}',
    );
  }

  MessageModel _resolveOptimisticImageMessage({
    required int conversationId,
    required int senderId,
    required String uploadFilePath,
    int? optimisticMessageId,
    String? previewFilePath,
  }) {
    if (optimisticMessageId != null) {
      final existingIndex = _messages.indexWhere(
        (message) => message.id == optimisticMessageId,
      );
      if (existingIndex != -1) {
        final existingMessage = _messages[existingIndex].copyWith(
          sendFailed: false,
        );
        _messages[existingIndex] = existingMessage;
        return existingMessage;
      }
    }

    final normalizedPreviewPath = previewFilePath?.trim();
    final optimisticMessage = _createOptimisticImageMessage(
      conversationId: conversationId,
      senderId: senderId,
      previewFilePath:
          normalizedPreviewPath != null && normalizedPreviewPath.isNotEmpty
              ? normalizedPreviewPath
              : uploadFilePath,
    );
    _messages.add(optimisticMessage);
    return optimisticMessage;
  }

  MessageModel _preserveOptimisticUiState({
    required MessageModel resolvedMessage,
    required MessageModel optimisticMessage,
  }) {
    final optimisticPreviewPath = optimisticMessage.mediaLocalPreviewPath;
    if (resolvedMessage.media == null ||
        optimisticPreviewPath == null ||
        optimisticPreviewPath.trim().isEmpty) {
      return resolvedMessage;
    }

    return resolvedMessage.copyWith(
      media: resolvedMessage.media!.copyWith(
        localPreviewPath: optimisticPreviewPath,
      ),
    );
  }

  int _findMatchingOptimisticTextIndex(MessageModel serverMessage) {
    if (serverMessage.id <= 0 || serverMessage.media != null) {
      return -1;
    }

    final normalizedContent = serverMessage.content?.trim();
    if (normalizedContent == null || normalizedContent.isEmpty) {
      return -1;
    }

    var bestIndex = -1;
    Duration? bestTimeDelta;

    for (var index = 0; index < _messages.length; index++) {
      final existingMessage = _messages[index];
      if (existingMessage.id >= 0 ||
          existingMessage.sendFailed ||
          existingMessage.conversationId != serverMessage.conversationId ||
          existingMessage.senderId != serverMessage.senderId ||
          existingMessage.media != null) {
        continue;
      }

      final existingContent = existingMessage.content?.trim();
      if (existingContent != normalizedContent) {
        continue;
      }

      final timeDelta =
          existingMessage.createdAt.difference(serverMessage.createdAt).abs();
      if (timeDelta > const Duration(minutes: 2)) {
        continue;
      }

      if (bestTimeDelta == null || timeDelta < bestTimeDelta) {
        bestIndex = index;
        bestTimeDelta = timeDelta;
      }
    }

    return bestIndex;
  }

  int _findMatchingOptimisticMediaIndex(MessageModel serverMessage) {
    if (serverMessage.id <= 0 || serverMessage.media == null) {
      return -1;
    }

    var bestIndex = -1;
    Duration? bestTimeDelta;

    for (var index = 0; index < _messages.length; index++) {
      final existingMessage = _messages[index];
      if (existingMessage.id >= 0 ||
          existingMessage.sendFailed ||
          existingMessage.conversationId != serverMessage.conversationId ||
          existingMessage.senderId != serverMessage.senderId ||
          existingMessage.media == null ||
          existingMessage.content != serverMessage.content) {
        continue;
      }

      final timeDelta =
          existingMessage.createdAt.difference(serverMessage.createdAt).abs();
      if (timeDelta > const Duration(minutes: 2)) {
        continue;
      }

      if (bestTimeDelta == null || timeDelta < bestTimeDelta) {
        bestIndex = index;
        bestTimeDelta = timeDelta;
      }
    }

    return bestIndex;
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
    return '$conversationId/$timestamp$normalizedExtension';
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
