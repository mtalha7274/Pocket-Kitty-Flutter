import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../core/resources/data_state.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../models/post_models.dart';
import '../core/utils/enums.dart';
import '../data/repositories/local/location/location_repo_local.dart';
import '../main.dart';
import '../models/auth_models.dart';
import 'auth_view_model.dart';

class CommunityFeedViewModel extends ChangeNotifier {
  final PostRepository _postRepository;
  final LocationRepoLocal _locationRepoLocal;

  List<Post> _posts = [];
  final Set<int> _likedPosts = {};
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  PostTopic? _selectedTopic;

  CommunityFeedViewModel(this._postRepository, this._locationRepoLocal);

  List<Post> get posts => _posts;
  Set<int> get likedPosts => _likedPosts;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;
  PostTopic? get selectedTopic => _selectedTopic;

  AppUser? get appUser =>
      navigatorKey.currentContext?.read<AuthViewModel>().appUser;

  LocationType? _locationType;
  LocationType? get locationType =>
      _locationType ?? _locationRepoLocal.getLocationType();
  void setLocationType(LocationType locationType) {
    _locationRepoLocal.saveLocationType(locationType);
    _locationType = locationType;
    notifyListeners();
    loadPosts(refresh: true, topic: _selectedTopic);
  }

  bool isPostLiked(int? postId) {
    return postId != null && _likedPosts.contains(postId);
  }

  Post? getPostById(int postId) {
    final index = _posts.indexWhere((post) => post.id == postId);
    if (index == -1) return null;
    return _posts[index];
  }

  static const int _initialLimit = 20;
  static const int _loadMoreLimit = 20;
  static const int _loadMoreThreshold = 10;

  Future<DataState<List<Post>>> _getPosts({
    required int limit,
    DateTime? lastCreatedAt,
    PostTopic? topic,
  }) async {
    return await _postRepository.getPosts(
        limit: limit,
        lastCreatedAt: lastCreatedAt,
        topic: topic,
        cityId:
            locationType == LocationType.city ? appUser?.location?.id : null,
        countryId: locationType == LocationType.country
            ? appUser?.location?.countryId
            : null);
  }

  Future<void> loadPosts({PostTopic? topic, bool refresh = false}) async {
    if (refresh) {
      _posts.clear();
      _hasMore = true;
    }

    if (_isLoading || (!_hasMore && !refresh)) return;

    _isLoading = true;
    _errorMessage = null;
    _selectedTopic = topic;
    notifyListeners();

    final limit = refresh ? _initialLimit : _loadMoreLimit;
    final lastCreatedAt = refresh
        ? null
        : _posts.isNotEmpty
            ? _posts.last.createdAt
            : null;

    final result = await _getPosts(
      limit: limit,
      lastCreatedAt: lastCreatedAt,
      topic: topic,
    );

    if (result is DataSuccess) {
      final newPosts = result.data ?? [];
      if (refresh) {
        _posts = newPosts;
        _likedPosts.clear();
        _likedPosts.addAll(
          newPosts
              .where((post) => post.isLikedByMe && post.id != null)
              .map((post) => post.id!),
        );
      } else {
        _posts.addAll(newPosts);
        _likedPosts.addAll(
          newPosts
              .where((post) => post.isLikedByMe && post.id != null)
              .map((post) => post.id!),
        );
      }
      _hasMore = newPosts.length == limit;
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadNewPosts({PostTopic? topic}) async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _getPosts(
      limit: _initialLimit,
      lastCreatedAt: null,
      topic: topic,
    );

    if (result is DataSuccess) {
      final newPosts = result.data ?? [];
      final existingPostIds = _posts.map((post) => post.id).toSet();

      final postsToAdd = newPosts
          .where(
              (post) => post.id != null && !existingPostIds.contains(post.id))
          .toList();

      if (postsToAdd.isNotEmpty) {
        _posts.insertAll(0, postsToAdd);
        _likedPosts.addAll(
          postsToAdd
              .where((post) => post.isLikedByMe && post.id != null)
              .map((post) => post.id!),
        );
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

      final lastCreatedAt = _posts.isNotEmpty ? _posts.last.createdAt : null;

      final result = await _getPosts(
        limit: _loadMoreLimit,
        lastCreatedAt: lastCreatedAt,
        topic: _selectedTopic,
      );

      if (result is DataSuccess) {
        final newPosts = result.data ?? [];
        _posts.addAll(newPosts);
        _likedPosts.addAll(
          newPosts
              .where((post) => post.isLikedByMe && post.id != null)
              .map((post) => post.id!),
        );
        _hasMore = newPosts.length == _loadMoreLimit;
      }

      _isLoadingMore = false;
      notifyListeners();
    }
  }

  void addPostAtTop(Post post) {
    _posts.insert(0, post);
    notifyListeners();
  }

  void upsertPost(Post post) {
    final index = _posts.indexWhere((item) => item.id == post.id);
    if (index == -1) {
      _posts.insert(0, post);
    } else {
      _posts[index] = post;
    }

    if (post.id != null) {
      if (post.isLikedByMe) {
        _likedPosts.add(post.id!);
      } else {
        _likedPosts.remove(post.id!);
      }
    }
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

  Future<void> toggleLike(int postId) async {
    if (appUser?.id == null) return;

    final postIndex = _posts.indexWhere((post) => post.id == postId);
    if (postIndex == -1) return;

    final post = _posts[postIndex];
    final isLiked = post.isLikedByMe;
    final oldLikesCount = post.likesCount;

    if (isLiked) {
      _likedPosts.remove(postId);
      _posts[postIndex] = post.copyWith(
        likesCount: (oldLikesCount - 1).clamp(0, double.infinity).toInt(),
        isLikedByMe: false,
      );
    } else {
      _likedPosts.add(postId);
      _posts[postIndex] = post.copyWith(
        likesCount: oldLikesCount + 1,
        isLikedByMe: true,
      );
    }
    notifyListeners();

    final result = isLiked
        ? await _postRepository.unlikePost(postId, appUser!.id!)
        : await _postRepository.likePost(postId, appUser!.id!);

    if (result is DataFailed) {
      if (isLiked) {
        _likedPosts.add(postId);
        _posts[postIndex] = post.copyWith(
          likesCount: oldLikesCount,
          isLikedByMe: true,
        );
      } else {
        _likedPosts.remove(postId);
        _posts[postIndex] = post.copyWith(
          likesCount: oldLikesCount,
          isLikedByMe: false,
        );
      }
      notifyListeners();
    }
  }
}
