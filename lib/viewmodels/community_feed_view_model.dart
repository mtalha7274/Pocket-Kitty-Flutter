import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/resources/data_state.dart';
import '../../core/utils/ui_utils.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../data/repositories/remote/storage/storage_repository.dart';
import '../../models/post_models.dart';
import '../core/utils/enums.dart';
import '../data/repositories/local/location/location_repo_local.dart';
import '../main.dart';
import '../models/auth_models.dart';
import 'auth_view_model.dart';

class CommunityFeedViewModel extends ChangeNotifier {
  final PostRepository _postRepository;
  final LocationRepoLocal _locationRepoLocal;
  final StorageRepository _storageRepository;

  List<Post> _posts = [];
  final Set<int> _likedPosts = {};
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  PostTopic? _selectedTopic;

  CommunityFeedViewModel(
      this._postRepository, this._locationRepoLocal, this._storageRepository);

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
      final freshPosts = result.data ?? [];
      final freshIds =
          freshPosts.where((p) => p.id != null).map((p) => p.id!).toSet();

      final merged = <Post>[
        ...freshPosts,
        ..._posts.where((p) => p.id != null && !freshIds.contains(p.id)),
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

  Future<void> uploadPostInBackground({
    required Post optimisticPost,
    String? title,
    required String content,
    required PostTopic topic,
    required List<String> originalImagePaths,
    required Map<String, String> compressedImages,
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
      topic: topic,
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
    List<PostMedia> uploadedMedia = [];

    if (originalImagePaths.isNotEmpty) {
      final compressedFiles = <File>[];
      final filePaths = <String>[];
      final mediaIndexes = <int>[];
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      for (int i = 0; i < originalImagePaths.length; i++) {
        final originalPath = originalImagePaths[i];
        final compressedPath = compressedImages[originalPath];

        if (compressedPath != null) {
          final file = File(compressedPath);
          if (await file.exists()) {
            final fileName = '${timestamp}_${i + 1}.webp';
            final filePath = 'posts/$postId/$fileName';
            compressedFiles.add(file);
            filePaths.add(filePath);
            mediaIndexes.add(i);
          }
        }
      }

      if (compressedFiles.isNotEmpty) {
        final uploadResult = await _storageRepository.uploadImages(
          bucket: AppConstants.communityStorageBucket,
          filePaths: filePaths,
          files: compressedFiles,
        );

        if (uploadResult is DataFailed) {
          _posts.remove(optimisticPost);
          notifyListeners();
          return;
        }

        if (uploadResult is DataSuccess) {
          final uploadedPaths = uploadResult.data!;
          final optimisticMedia = optimisticPost.mediaUrls ?? [];

          for (int j = 0; j < uploadedPaths.length; j++) {
            final origIndex = mediaIndexes[j];
            final dims = origIndex < optimisticMedia.length
                ? optimisticMedia[origIndex]
                : null;
            uploadedMedia.add(PostMedia(
              url: uploadedPaths[j],
              width: dims?.width,
              height: dims?.height,
            ));
          }
        }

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
