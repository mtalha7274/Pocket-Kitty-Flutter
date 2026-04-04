import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import '../core/constants/view_constants.dart';
import '../core/resources/data_state.dart';
import '../core/utils/enums.dart';
import '../core/utils/ui_utils.dart';
import '../models/post_topic_model.dart';
import '../data/repositories/local/location/location_repo_local.dart';
import '../data/repositories/local/posts/topics_local_repo.dart';
import '../data/repositories/remote/posts/post_repository.dart';
import '../data/repositories/remote/post_topic/post_topics_repo.dart';
import '../data/repositories/remote/posts/user_repository.dart';
import '../main.dart';
import '../models/auth_models.dart';
import '../models/post_models.dart';
import 'auth_view_model.dart';

class CommunityFeedViewModel extends ChangeNotifier {
  final PostRepository _postRepository;
  final UserRepository _userRepository;
  final LocationRepoLocal _locationRepoLocal;
  final TopicsLocalRepo _topicsLocalRepo;
  final TopicsRemoteRepo _topicsRemoteRepo;

  List<Post> _posts = [];
  final List<PostTopicModel> _topics = [];
  final Set<int> _likedPosts = {};
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isTopicsLoading = false;
  bool _hasMore = true;
  String? _errorMessage;
  PostTopicModel? _selectedTopic;
  Future<void>? _topicsLoadFuture;
  bool _hasTriggeredSilentTopicsRefresh = false;

  CommunityFeedViewModel(
    this._postRepository,
    this._userRepository,
    this._locationRepoLocal,
    this._topicsLocalRepo,
    this._topicsRemoteRepo,
  ) {
    _hydrateTopicsFromCache();
  }

  List<Post> get posts => _posts;
  List<PostTopicModel> get topics => List.unmodifiable(_topics);
  Set<int> get likedPosts => _likedPosts;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isTopicsLoading => _isTopicsLoading;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;
  PostTopicModel? get selectedTopic => _selectedTopic;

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

  void _hydrateTopicsFromCache() {
    final cachedTopics = _topicsLocalRepo.getTopics();
    if (cachedTopics == null || cachedTopics.isEmpty) {
      return;
    }

    _applyTopics(cachedTopics);
    _refreshTopicsInBackground();
  }

  Future<void> ensureTopicsLoaded() async {
    if (_topics.isNotEmpty) {
      _refreshTopicsInBackground();
      return;
    }

    if (_topicsLoadFuture != null) {
      return _topicsLoadFuture!;
    }

    final future = _loadTopicsFromRemote(silent: false);
    _topicsLoadFuture = future;
    try {
      await future;
    } finally {
      if (identical(_topicsLoadFuture, future)) {
        _topicsLoadFuture = null;
      }
    }
  }

  void _refreshTopicsInBackground() {
    if (_hasTriggeredSilentTopicsRefresh) {
      return;
    }

    _hasTriggeredSilentTopicsRefresh = true;
    unawaited(_loadTopicsFromRemote(silent: true));
  }

  Future<void> _loadTopicsFromRemote({required bool silent}) async {
    if (!silent) {
      _isTopicsLoading = true;
      notifyListeners();
    }

    final result = await _topicsRemoteRepo.getTopics();
    if (result is DataSuccess<List<PostTopicModel>> && result.data != null) {
      final topics = result.data!;
      _applyTopics(topics);
      unawaited(_topicsLocalRepo.saveTopics(topics));
      notifyListeners();
    }

    if (!silent) {
      _isTopicsLoading = false;
      notifyListeners();
    }
  }

  void _applyTopics(List<PostTopicModel> topics) {
    _topics
      ..clear()
      ..addAll(topics);

    final selectedTopicId = _selectedTopic?.id;
    if (selectedTopicId == null) {
      return;
    }

    for (final topic in _topics) {
      if (topic.id == selectedTopicId) {
        _selectedTopic = topic;
        return;
      }
    }

    _selectedTopic = null;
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
    PostTopicModel? topic,
  }) async {
    return await _postRepository.getPosts(
        limit: limit,
        lastCreatedAt: lastCreatedAt,
        topicId: topic?.id,
        topicSlug: topic?.slug,
        cityId:
            locationType == LocationType.city ? appUser?.location?.id : null,
        countryId: locationType == LocationType.country
            ? appUser?.location?.countryId
            : null);
  }

  Future<void> loadPosts({PostTopicModel? topic, bool refresh = false}) async {
    if (refresh) {
      _posts.removeWhere((p) => !p.isUploading);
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
        final uploading = List<Post>.from(_posts);
        _posts = [...uploading, ...newPosts];
        _likedPosts.clear();
        _likedPosts.addAll(
          _posts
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

  Future<void> loadNewPosts({PostTopicModel? topic}) async {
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
      final freshPosts = result.data ?? [];
      final freshIds =
          freshPosts.where((p) => p.id != null).map((p) => p.id!).toSet();

      final uploading = _posts.where((p) => p.isUploading).toList();
      final merged = <Post>[
        ...uploading,
        ...freshPosts,
        ..._posts.where(
          (p) => !p.isUploading && p.id != null && !freshIds.contains(p.id),
        ),
      ];

      _posts = merged;
      _likedPosts.clear();
      _likedPosts.addAll(
        _posts
            .where((post) => post.isLikedByMe && post.id != null)
            .map((post) => post.id!),
      );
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

  void updatePostInFeed(Post updatedPost) {
    final index = _posts.indexWhere((post) => post.id == updatedPost.id);
    if (index == -1) return;

    // Post-detail refreshes should update the existing feed item in place
    // without reloading or reordering the feed list.
    _posts[index] = updatedPost;

    if (updatedPost.id != null) {
      if (updatedPost.isLikedByMe) {
        _likedPosts.add(updatedPost.id!);
      } else {
        _likedPosts.remove(updatedPost.id!);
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

  Future<DataState<void>> hidePost(int postId) async {
    _errorMessage = null;

    final removedIndex = _posts.indexWhere((post) => post.id == postId);
    Post? removedPost;
    if (removedIndex != -1) {
      removedPost = _posts.removeAt(removedIndex);
      notifyListeners();
    }

    final result = await _postRepository.hidePost(postId);
    if (result is DataFailed) {
      _errorMessage = result.error;
      if (removedPost != null) {
        final safeIndex = removedIndex.clamp(0, _posts.length);
        _posts.insert(safeIndex, removedPost);
        notifyListeners();
      }
    }

    return result;
  }

  Future<DataState<void>> reportPost(ReportPostRequest request) async {
    _errorMessage = null;
    final result = await _postRepository.reportPost(request);
    if (result is DataFailed) {
      _errorMessage = result.error;
    }
    return result;
  }

  Future<DataState<void>> blockUser(int userId) async {
    _errorMessage = null;
    final result = await _userRepository.blockUser(userId);
    if (result is DataSuccess) {
      unawaited(refreshCurrentFeed());
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }
    return result;
  }

  Future<void> refreshCurrentFeed() async {
    await loadPosts(topic: _selectedTopic, refresh: true);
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

  Future<void> uploadPostInBackground({
    required Post optimisticPost,
    String? title,
    required String content,
    PostTopicModel? topic,
    required List<PostMediaUpload> mediaUploads,
    required int? locationId,
  }) async {
    addPostAtTop(optimisticPost);

    final appUser = navigatorKey.currentContext?.read<AuthViewModel>().appUser;
    if (appUser == null || appUser.id == null) {
      _posts.remove(optimisticPost);
      notifyListeners();
      return;
    }

    final now = DateTime.now();
    final normalizedTitle = title?.trim();
    final postToInsert = Post(
      authorId: appUser.id!,
      title: (normalizedTitle == null || normalizedTitle.isEmpty)
          ? null
          : normalizedTitle,
      content: content,
      topicId: topic?.id,
      topicName: topic?.name,
      topicSlug: topic?.slug,
      topicIsOfficial: topic?.isOfficial,
      mediaUrls: null,
      updatedAt: now,
      locationId: locationId,
    );

    final result = await _postRepository.createPost(postToInsert);

    if (result is DataFailed || result.data?.id == null) {
      _posts.remove(optimisticPost);
      notifyListeners();
      return;
    }

    final postId = result.data!.id!;
    if (mediaUploads.isNotEmpty) {
      final uploadResult = await _postRepository.uploadPostMedia(
        userId: appUser.id!,
        postId: postId,
        mediaUploads: mediaUploads,
      );

      if (uploadResult is DataFailed) {
        _posts.remove(optimisticPost);
        notifyListeners();
        return;
      }

      final uploadedMedia = uploadResult.data ?? [];
      if (uploadedMedia.isNotEmpty) {
        final updateResult = await _postRepository.updatePost(
          postId,
          {
            'media_urls': uploadedMedia.map((m) => m.toJson()).toList(),
          },
        );

        if (updateResult is DataFailed) {
          _posts.remove(optimisticPost);
          notifyListeners();
          return;
        }
      }
    }

    final viewResult = await _postRepository.getPostById(postId);
    if (viewResult is DataSuccess && viewResult.data != null) {
      _replaceOptimisticPost(optimisticPost, viewResult.data!);
    } else {
      _replaceOptimisticPost(optimisticPost, result.data!);
    }
    showToast(ViewConstants.postIsLive);
  }

  void _replaceOptimisticPost(Post optimisticPost, Post serverPost) {
    final index = _posts.indexOf(optimisticPost);
    if (index != -1) {
      _posts[index] = serverPost.copyWith(isUploading: false);
    } else {
      _posts.insert(0, serverPost.copyWith(isUploading: false));
    }
    notifyListeners();
  }
}
