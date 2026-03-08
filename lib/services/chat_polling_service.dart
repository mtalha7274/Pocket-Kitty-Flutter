import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/resources/data_state.dart';
import '../core/utils/helpers.dart';
import '../data/repositories/remote/chat_repository_remote.dart';
import '../models/message_model.dart';

typedef OnNewMessages = FutureOr<void> Function(List<MessageModel> messages);
typedef OnConversationsUpdated = FutureOr<void> Function();
typedef OnUnreadCountUpdated = FutureOr<void> Function(int unreadCount);

class ChatPollingService with WidgetsBindingObserver {
  final ChatRepositoryRemote _chatRepositoryRemote;

  Timer? _messageTimer;
  Timer? _conversationsTimer;
  Timer? _unreadTimer;

  int? _messageConversationId;
  int _messageSinceId = 0;
  OnNewMessages? _onNewMessages;

  OnConversationsUpdated? _onConversationsUpdated;

  int? _unreadPollingUserId;
  OnUnreadCountUpdated? _onUnreadCountUpdated;

  bool _isDisposed = false;
  bool _isMessagePolling = false;
  bool _isConversationsPolling = false;
  bool _isUnreadPolling = false;

  int _messageGeneration = 0;
  int _conversationsGeneration = 0;
  int _unreadGeneration = 0;

  bool _isMessageRequestInFlight = false;
  bool _isConversationsCallbackInFlight = false;
  bool _isUnreadRequestInFlight = false;

  ChatPollingService(this._chatRepositoryRemote) {
    WidgetsBinding.instance.addObserver(this);
  }

  void startMessagePolling({
    required int conversationId,
    required int sinceMessageId,
    required OnNewMessages onNewMessages,
  }) {
    _messageGeneration++;
    _messageConversationId = conversationId;
    _messageSinceId = sinceMessageId < 0 ? 0 : sinceMessageId;
    _onNewMessages = onNewMessages;
    _isMessagePolling = true;
    _cancelMessageTimer();

    if (!_canRunTimers) return;

    unawaited(_pollMessages(_messageGeneration));
    _messageTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(_pollMessages(_messageGeneration)),
    );
  }

  void stopMessagePolling() {
    _messageGeneration++;
    _isMessagePolling = false;
    _messageConversationId = null;
    _messageSinceId = 0;
    _onNewMessages = null;
    _cancelMessageTimer();
  }

  void startConversationsPolling({
    required OnConversationsUpdated onConversationsUpdated,
  }) {
    _conversationsGeneration++;
    _onConversationsUpdated = onConversationsUpdated;
    _isConversationsPolling = true;
    _cancelConversationsTimer();

    if (!_canRunTimers) return;

    _conversationsTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_notifyConversationsUpdated(_conversationsGeneration)),
    );
  }

  void stopConversationsPolling() {
    _conversationsGeneration++;
    _isConversationsPolling = false;
    _onConversationsUpdated = null;
    _cancelConversationsTimer();
  }

  void startUnreadPolling({
    required int currentUserId,
    required OnUnreadCountUpdated onUnreadCountUpdated,
  }) {
    _unreadGeneration++;
    _unreadPollingUserId = currentUserId;
    _onUnreadCountUpdated = onUnreadCountUpdated;
    _isUnreadPolling = true;
    _cancelUnreadTimer();

    if (!_canRunTimers) return;

    unawaited(_pollUnreadCount(_unreadGeneration));
    _unreadTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => unawaited(_pollUnreadCount(_unreadGeneration)),
    );
  }

  void stopUnreadPolling() {
    _unreadGeneration++;
    _isUnreadPolling = false;
    _unreadPollingUserId = null;
    _onUnreadCountUpdated = null;
    _cancelUnreadTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isDisposed) return;

    if (state == AppLifecycleState.resumed) {
      _resumeActiveTimers();
      return;
    }

    _cancelAllTimers();
  }

  void dispose() {
    if (_isDisposed) return;

    _isDisposed = true;
    _cancelAllTimers();
    WidgetsBinding.instance.removeObserver(this);
  }

  bool get _canRunTimers {
    if (_isDisposed) return false;
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    return lifecycleState == null ||
        lifecycleState == AppLifecycleState.resumed;
  }

  Future<void> _pollMessages(int generation) async {
    if (_isDisposed ||
        !_isMessagePolling ||
        _isMessageRequestInFlight ||
        generation != _messageGeneration) {
      return;
    }

    final conversationId = _messageConversationId;
    final callback = _onNewMessages;
    if (conversationId == null || callback == null) {
      return;
    }

    _isMessageRequestInFlight = true;
    try {
      final result = await _chatRepositoryRemote.getMessagesSince(
        conversationId: conversationId,
        sinceMessageId: _messageSinceId,
      );

      if (_isDisposed || generation != _messageGeneration) {
        return;
      }

      if (result is DataSuccess<List<MessageModel>>) {
        final newMessages = result.data ?? const <MessageModel>[];
        if (newMessages.isEmpty) {
          return;
        }

        _messageSinceId = newMessages.last.id;
        try {
          await Future.sync(() => callback(newMessages));
        } catch (error, stackTrace) {
          printLog(
              '[CHAT POLLING] Message callback failed: $error\n$stackTrace');
        }
      } else if (result is DataFailed<List<MessageModel>>) {
        printLog('[CHAT POLLING] Message polling failed: ${result.error}');
      }
    } catch (error, stackTrace) {
      printLog('[CHAT POLLING] Message polling crashed: $error\n$stackTrace');
    } finally {
      _isMessageRequestInFlight = false;
    }
  }

  Future<void> _notifyConversationsUpdated(int generation) async {
    if (_isDisposed ||
        !_isConversationsPolling ||
        _isConversationsCallbackInFlight ||
        generation != _conversationsGeneration) {
      return;
    }

    final callback = _onConversationsUpdated;
    if (callback == null) {
      return;
    }

    _isConversationsCallbackInFlight = true;
    try {
      await Future.sync(callback);
    } catch (error, stackTrace) {
      printLog(
        '[CHAT POLLING] Conversations callback failed: $error\n$stackTrace',
      );
    } finally {
      _isConversationsCallbackInFlight = false;
    }
  }

  Future<void> _pollUnreadCount(int generation) async {
    if (_isDisposed ||
        !_isUnreadPolling ||
        _isUnreadRequestInFlight ||
        generation != _unreadGeneration) {
      return;
    }

    final currentUserId = _unreadPollingUserId;
    final callback = _onUnreadCountUpdated;
    if (currentUserId == null || callback == null) {
      return;
    }

    _isUnreadRequestInFlight = true;
    try {
      final result = await _chatRepositoryRemote.getUnreadCount(
        currentUserId: currentUserId,
      );

      if (_isDisposed || generation != _unreadGeneration) {
        return;
      }

      if (result is DataSuccess<int>) {
        final unreadCount = result.data ?? 0;
        try {
          await Future.sync(() => callback(unreadCount));
        } catch (error, stackTrace) {
          printLog(
              '[CHAT POLLING] Unread callback failed: $error\n$stackTrace');
        }
      } else if (result is DataFailed<int>) {
        printLog('[CHAT POLLING] Unread polling failed: ${result.error}');
      }
    } catch (error, stackTrace) {
      printLog('[CHAT POLLING] Unread polling crashed: $error\n$stackTrace');
    } finally {
      _isUnreadRequestInFlight = false;
    }
  }

  void _resumeActiveTimers() {
    if (_isMessagePolling &&
        _messageConversationId != null &&
        _onNewMessages != null) {
      startMessagePolling(
        conversationId: _messageConversationId!,
        sinceMessageId: _messageSinceId,
        onNewMessages: _onNewMessages!,
      );
    }

    if (_isConversationsPolling && _onConversationsUpdated != null) {
      startConversationsPolling(
        onConversationsUpdated: _onConversationsUpdated!,
      );
      unawaited(_notifyConversationsUpdated(_conversationsGeneration));
    }

    if (_isUnreadPolling &&
        _unreadPollingUserId != null &&
        _onUnreadCountUpdated != null) {
      startUnreadPolling(
        currentUserId: _unreadPollingUserId!,
        onUnreadCountUpdated: _onUnreadCountUpdated!,
      );
    }
  }

  void _cancelAllTimers() {
    _cancelMessageTimer();
    _cancelConversationsTimer();
    _cancelUnreadTimer();
  }

  void _cancelMessageTimer() {
    _messageTimer?.cancel();
    _messageTimer = null;
  }

  void _cancelConversationsTimer() {
    _conversationsTimer?.cancel();
    _conversationsTimer = null;
  }

  void _cancelUnreadTimer() {
    _unreadTimer?.cancel();
    _unreadTimer = null;
  }
}
