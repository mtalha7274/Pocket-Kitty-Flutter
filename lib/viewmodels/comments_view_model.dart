import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../core/constants/app_constants.dart';
import '../../core/resources/data_state.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../data/repositories/remote/storage/storage_repository.dart';
import '../../models/post_models.dart';
import '../core/constants/view_constants.dart';
import 'auth_view_model.dart';

class CommentsViewModel extends ChangeNotifier {
  final PostRepository _postRepository;
  final AuthViewModel _authViewModel;
  final StorageRepository _storageRepository;
  final int postId;

  List<PostComment> _comments = [];
  final Map<int, Map<String, dynamic>> _authors = {};
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isCreating = false;
  bool _hasMore = true;
  String? _errorMessage;

  CommentsViewModel(
    this._postRepository,
    this._authViewModel,
    this._storageRepository,
    this.postId,
  );

  List<PostComment> get comments => _comments;
  Map<int, Map<String, dynamic>> get authors => _authors;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isCreating => _isCreating;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;

  static const int _initialLimit = 25;
  static const int _loadMoreLimit = 25;
  static const int _loadMoreThreshold = 15;

  Future<void> loadComments({bool refresh = false}) async {
    if (refresh) {
      _comments.clear();
      _authors.clear();
      _hasMore = true;
    }

    if (_isLoading || (!_hasMore && !refresh)) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final limit = refresh ? _initialLimit : _loadMoreLimit;
    final lastCreatedAt = refresh
        ? null
        : _comments.isNotEmpty
            ? _comments.last.createdAt
            : null;

    final result = await _postRepository.getComments(
      postId: postId,
      limit: limit,
      lastCreatedAt: lastCreatedAt,
    );

    if (result is DataSuccess) {
      final newComments = result.data ?? [];
      if (refresh) {
        _comments = newComments;
      } else {
        _comments.addAll(newComments);
      }
      _hasMore = newComments.length == limit;

      final authorIds =
          newComments.map((comment) => comment.authorId).toSet().toList();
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
    final remainingComments = _comments.length - currentIndex;
    if (remainingComments <= _loadMoreThreshold &&
        _hasMore &&
        !_isLoadingMore) {
      _isLoadingMore = true;
      notifyListeners();

      final lastCreatedAt =
          _comments.isNotEmpty ? _comments.last.createdAt : null;

      final result = await _postRepository.getComments(
        postId: postId,
        limit: _loadMoreLimit,
        lastCreatedAt: lastCreatedAt,
      );

      if (result is DataSuccess) {
        final newComments = result.data ?? [];
        _comments.addAll(newComments);
        _hasMore = newComments.length == _loadMoreLimit;

        final authorIds =
            newComments.map((comment) => comment.authorId).toSet().toList();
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

  Future<DataState<PostComment>> createComment({
    required String content,
    String? imagePath,
  }) async {
    _isCreating = true;
    _errorMessage = null;
    notifyListeners();

    final appUser = _authViewModel.appUser;
    if (appUser == null || appUser.id == null) {
      _isCreating = false;
      _errorMessage = ViewConstants.userNotFound;
      notifyListeners();
      return DataFailed(_errorMessage!);
    }

    final now = DateTime.now();
    final comment = PostComment(
      postId: postId,
      authorId: appUser.id!,
      content: content,
      updatedAt: now,
    );

    final result = await _postRepository.createComment(comment);

    if (result is DataFailed) {
      _isCreating = false;
      _errorMessage = result.error;
      notifyListeners();
      return result;
    }

    if (result is DataSuccess && imagePath != null) {
      final newComment = result.data!;
      final commentId = newComment.id;

      if (commentId != null) {
        final file = File(imagePath);
        if (await file.exists()) {
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final fileName = '$timestamp.webp';
          final filePath = 'comments/$commentId/$fileName';

          final uploadResult = await _storageRepository.uploadImage(
            bucket: AppConstants.communityStorageBucket,
            filePath: filePath,
            file: file,
          );

          if (uploadResult is DataSuccess) {
            final updateResult = await _postRepository.updateComment(
              commentId,
              {
                'media_urls': [filePath]
              },
            );

            if (updateResult is DataSuccess && updateResult.data != null) {
              _comments.insert(0, updateResult.data!);
            } else {
              _comments.insert(0, newComment);
            }
          } else {
            _comments.insert(0, newComment);
          }
        } else {
          _comments.insert(0, newComment);
        }
      } else {
        _comments.insert(0, newComment);
      }
    } else if (result is DataSuccess) {
      final newComment = result.data!;
      _comments.insert(0, newComment);
    }

    if (result is DataSuccess) {
      final authorData = {
        'id': appUser.id,
        'name': appUser.name,
        'photo_url': appUser.photoUrl,
      };
      _authors[appUser.id!] = authorData;
    }

    _isCreating = false;
    notifyListeners();
    return result;
  }

  Future<void> toggleLike(int commentId) async {
    final appUser = _authViewModel.appUser;
    if (appUser?.id == null) return;

    final commentIndex =
        _comments.indexWhere((comment) => comment.id == commentId);
    if (commentIndex == -1) return;

    final comment = _comments[commentIndex];
    final isLiked = comment.isLikedByMe;
    final oldLikesCount = comment.likesCount;

    if (isLiked) {
      _comments[commentIndex] = comment.copyWith(
        likesCount: (oldLikesCount - 1).clamp(0, double.infinity).toInt(),
        isLikedByMe: false,
      );
    } else {
      _comments[commentIndex] = comment.copyWith(
        likesCount: oldLikesCount + 1,
        isLikedByMe: true,
      );
    }
    notifyListeners();

    final result = isLiked
        ? await _postRepository.unlikeComment(commentId, appUser!.id!)
        : await _postRepository.likeComment(commentId, appUser!.id!);

    if (result is DataFailed) {
      if (isLiked) {
        _comments[commentIndex] = comment.copyWith(
          likesCount: oldLikesCount,
          isLikedByMe: true,
        );
      } else {
        _comments[commentIndex] = comment.copyWith(
          likesCount: oldLikesCount,
          isLikedByMe: false,
        );
      }
      notifyListeners();
    }
  }
}
