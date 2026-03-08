import 'package:flutter/foundation.dart';

import '../core/constants/view_constants.dart';
import '../core/resources/data_state.dart';
import '../data/repositories/remote/chat_repository_remote.dart';
import '../models/conversation_model.dart';
import '../services/chat_polling_service.dart';

class ConversationsViewModel extends ChangeNotifier {
  final ChatRepositoryRemote _chatRepositoryRemote;
  final ChatPollingService _chatPollingService;

  List<ConversationModel> _conversations = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  int _unreadCount = 0;
  bool _isDisposed = false;

  static const int _pageSize = 20;

  ConversationsViewModel(
    this._chatRepositoryRemote,
    this._chatPollingService,
  );

  List<ConversationModel> get conversations => _conversations;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;
  int get unreadCount => _unreadCount;
  bool get hasUnreadMessages => _unreadCount > 0;

  Future<void> loadConversations(
    int currentUserId, {
    bool silent = false,
  }) async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    if (!silent) {
      _notifySafely();
    }

    final result = await _chatRepositoryRemote.getConversations(
      userId: currentUserId,
      limit: _pageSize,
      cursor: null,
    );

    var shouldNotify = !silent;
    if (result is DataSuccess) {
      _conversations = result.data ?? [];
      _hasMore = _conversations.length == _pageSize;
      shouldNotify = true;
    } else if (result is DataFailed) {
      if (!silent) {
        _errorMessage = result.error;
      }
    }

    _isLoading = false;
    if (shouldNotify) {
      _notifySafely();
    }
  }

  Future<void> loadMore(int currentUserId) async {
    if (_isLoadingMore || !_hasMore || _conversations.isEmpty) return;

    _isLoadingMore = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _chatRepositoryRemote.getConversations(
      userId: currentUserId,
      limit: _pageSize,
      cursor: _conversations.last.lastMessageAt,
    );

    if (result is DataSuccess) {
      final newConversations = result.data ?? [];
      final existingIds =
          _conversations.map((conversation) => conversation.id).toSet();
      _conversations.addAll(
        newConversations.where(
          (conversation) => !existingIds.contains(conversation.id),
        ),
      );
      _hasMore = newConversations.length == _pageSize;
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isLoadingMore = false;
    notifyListeners();
  }

  Future<void> deleteConversation(int conversationId, int currentUserId) async {
    final index = _conversations
        .indexWhere((conversation) => conversation.id == conversationId);
    if (index == -1) {
      _errorMessage = ViewConstants.somethingWentWrong;
      notifyListeners();
      return;
    }

    final conversation = _conversations[index];
    final result = await _chatRepositoryRemote.deleteConversation(
      conversationId: conversationId,
      currentUserId: currentUserId,
      isParticipant1: conversation.participant1Id == currentUserId,
    );

    if (result is DataSuccess) {
      _conversations.removeAt(index);
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    notifyListeners();
  }

  Future<ConversationModel?> getOrCreateConversation({
    required int currentUserId,
    required int otherUserId,
  }) async {
    _errorMessage = null;

    final result = await _chatRepositoryRemote.getOrCreateConversation(
      currentUserId: currentUserId,
      otherUserId: otherUserId,
    );

    if (result is DataSuccess) {
      return result.data;
    }

    if (result is DataFailed) {
      _errorMessage = result.error;
      notifyListeners();
    }

    return null;
  }

  void startListPolling(int currentUserId) {
    _chatPollingService.startConversationsPolling(
      onConversationsUpdated: () => loadConversations(
        currentUserId,
        silent: true,
      ),
    );
  }

  void stopListPolling() {
    _chatPollingService.stopConversationsPolling();
  }

  void startUnreadPolling(int currentUserId) {
    _chatPollingService.startUnreadPolling(
      currentUserId: currentUserId,
      onUnreadCountUpdated: (count) {
        if (_unreadCount == count) {
          return;
        }

        _unreadCount = count;
        _notifySafely();
      },
    );
  }

  void stopUnreadPolling({bool resetCount = true}) {
    _chatPollingService.stopUnreadPolling();
    if (!resetCount || _unreadCount == 0) {
      return;
    }

    _unreadCount = 0;
    _notifySafely();
  }

  void refreshConversation(ConversationModel updated) {
    _conversations.removeWhere((conversation) => conversation.id == updated.id);
    _conversations.insert(0, updated);
    _notifySafely();
  }

  void replaceConversation(ConversationModel updated) {
    final index = _conversations
        .indexWhere((conversation) => conversation.id == updated.id);
    if (index == -1) return;

    _conversations[index] = updated;
    _notifySafely();
  }

  void _notifySafely() {
    if (_isDisposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    stopListPolling();
    stopUnreadPolling(resetCount: false);
    super.dispose();
  }
}
