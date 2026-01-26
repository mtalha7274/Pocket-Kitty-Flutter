import 'package:flutter/foundation.dart';
import '../../core/resources/data_state.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../models/post_models.dart';

class CommunityFeedViewModel extends ChangeNotifier {
  final PostRepository _postRepository;

  List<Post> _posts = [];
  final Map<int, Map<String, dynamic>> _authors = {};
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  PostTopic? _selectedTopic;

  CommunityFeedViewModel(this._postRepository);

  List<Post> get posts => _posts;
  Map<int, Map<String, dynamic>> get authors => _authors;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;
  PostTopic? get selectedTopic => _selectedTopic;

  static const int _initialLimit = 20;
  static const int _loadMoreLimit = 10;
  static const int _loadMoreThreshold = 10;

  Future<void> loadPosts({PostTopic? topic, bool refresh = false}) async {
    if (refresh) {
      _posts.clear();
      _authors.clear();
      _hasMore = true;
    }

    if (_isLoading || (!_hasMore && !refresh)) return;

    _isLoading = true;
    _errorMessage = null;
    _selectedTopic = topic;
    notifyListeners();

    final offset = refresh ? 0 : _posts.length;
    final limit = refresh ? _initialLimit : _loadMoreLimit;

    final result = await _postRepository.getPosts(
      limit: limit,
      offset: offset,
      topic: topic,
    );

    if (result is DataSuccess) {
      final newPosts = result.data ?? [];
      if (refresh) {
        _posts = newPosts;
      } else {
        _posts.addAll(newPosts);
      }
      _hasMore = newPosts.length == limit;

      final authorIds = newPosts.map((post) => post.authorId).toSet().toList();
      if (authorIds.isNotEmpty) {
        final authorsResult = await _postRepository.getAuthorsByIds(authorIds);
        if (authorsResult is DataSuccess) {
          _authors.addAll(authorsResult.data ?? {});
        }
      }
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadMoreIfNeeded(int currentIndex) async {
    final remainingPosts = _posts.length - currentIndex;
    if (remainingPosts <= _loadMoreThreshold && _hasMore && !_isLoadingMore) {
      _isLoadingMore = true;
      notifyListeners();

      final result = await _postRepository.getPosts(
        limit: _loadMoreLimit,
        offset: _posts.length,
        topic: _selectedTopic,
      );

      if (result is DataSuccess) {
        final newPosts = result.data ?? [];
        _posts.addAll(newPosts);
        _hasMore = newPosts.length == _loadMoreLimit;

        final authorIds =
            newPosts.map((post) => post.authorId).toSet().toList();
        if (authorIds.isNotEmpty) {
          final authorsResult =
              await _postRepository.getAuthorsByIds(authorIds);
          if (authorsResult is DataSuccess) {
            _authors.addAll(authorsResult.data ?? {});
          }
        }
      }

      _isLoadingMore = false;
      notifyListeners();
    }
  }

  void addPostAtTop(Post post, Map<String, dynamic> author) {
    _posts.insert(0, post);
    _authors[post.authorId] = author;
    notifyListeners();
  }

  Future<bool> deletePost(int postId) async {
    final result = await _postRepository.deletePost(postId);

    if (result is DataSuccess) {
      _posts.removeWhere((post) => post.id == postId);
      notifyListeners();
      return true;
    }

    return false;
  }
}
