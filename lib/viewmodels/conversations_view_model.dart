import 'package:flutter/foundation.dart';

import '../core/constants/view_constants.dart';
import '../core/resources/data_state.dart';
import '../data/repositories/remote/chat_repository_remote.dart';
import '../models/conversation_model.dart';

class ConversationsViewModel extends ChangeNotifier {
  final ChatRepositoryRemote _chatRepositoryRemote;

  List<ConversationModel> _conversations = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;

  static const int _pageSize = 20;

  ConversationsViewModel(this._chatRepositoryRemote);

  List<ConversationModel> get conversations => _conversations;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;

  Future<void> loadConversations(int currentUserId) async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _chatRepositoryRemote.getConversations(
      userId: currentUserId,
      limit: _pageSize,
      cursor: null,
    );

    if (result is DataSuccess) {
      _conversations = result.data ?? [];
      _hasMore = _conversations.length == _pageSize;
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isLoading = false;
    notifyListeners();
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

  void refreshConversation(ConversationModel updated) {
    _conversations.removeWhere((conversation) => conversation.id == updated.id);
    _conversations.insert(0, updated);
    notifyListeners();
  }

  void replaceConversation(ConversationModel updated) {
    final index = _conversations
        .indexWhere((conversation) => conversation.id == updated.id);
    if (index == -1) return;

    _conversations[index] = updated;
    notifyListeners();
  }
}
