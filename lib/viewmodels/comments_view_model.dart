import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../core/constants/app_constants.dart';
import '../../core/resources/data_state.dart';
import '../../core/utils/community_storage_paths.dart';
import '../../core/utils/media_upload_content_type.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../data/repositories/remote/storage/storage_repository.dart';
import '../../models/post_models.dart';
import '../../models/storage_upload_models.dart';
import '../core/constants/view_constants.dart';
import 'auth_view_model.dart';

class CommentsViewModel extends ChangeNotifier {
  final PostRepository _postRepository;
  final AuthViewModel _authViewModel;
  final StorageRepository _storageRepository;
  final int postId;

  List<PostComment> _comments = [];
  final Map<int, Map<String, dynamic>> _authors = {};
  final Map<int, List<PostComment>> _replies = {};
  final Set<int> _loadingReplies = {};
  final Map<int, bool> _repliesHasMore = {};
  bool _isLoading = false;
  bool _isLoadingMore = false;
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
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;

  void cacheAuthors(Map<int, Map<String, dynamic>> authors) {
    if (authors.isEmpty) return;
    _authors.addAll(authors);
    notifyListeners();
  }

  static const int _initialLimit = 25;
  static const int _loadMoreLimit = 25;
  static const int _loadMoreThreshold = 15;
  static const int _repliesLimit = 10;

  List<PostComment> getRepliesForComment(int commentId) {
    return _replies[commentId] ?? [];
  }

  bool isLoadingRepliesFor(int commentId) {
    return _loadingReplies.contains(commentId);
  }

  bool hasMoreRepliesFor(PostComment comment) {
    if (comment.id == null || comment.repliesCount == 0) return false;
    final loaded = _replies[comment.id]?.length ?? 0;
    if (_repliesHasMore.containsKey(comment.id)) {
      return _repliesHasMore[comment.id]!;
    }
    return comment.repliesCount > loaded;
  }

  PostComment? findLoadedCommentById(int commentId) {
    for (final comment in _comments) {
      if (comment.id == commentId) return comment;
    }

    for (final replies in _replies.values) {
      for (final reply in replies) {
        if (reply.id == commentId) return reply;
      }
    }

    return null;
  }

  bool updateLoadedComment(PostComment updatedComment) {
    final updatedCommentId = updatedComment.id;
    if (updatedCommentId == null) return false;

    final commentIndex =
        _comments.indexWhere((comment) => comment.id == updatedCommentId);
    if (commentIndex != -1) {
      _comments[commentIndex] = updatedComment;
      notifyListeners();
      return true;
    }

    for (final entry in _replies.entries) {
      final replyIndex =
          entry.value.indexWhere((reply) => reply.id == updatedCommentId);
      if (replyIndex != -1) {
        entry.value[replyIndex] = updatedComment;
        notifyListeners();
        return true;
      }
    }

    return false;
  }

  Future<void> loadComments({bool refresh = false}) async {
    if (refresh) {
      _comments.clear();
      _authors.clear();
      _replies.clear();
      _loadingReplies.clear();
      _repliesHasMore.clear();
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

  Future<bool> refreshNewComments() async {
    if (_isLoading) return false;

    final result = await _postRepository.getComments(
      postId: postId,
      limit: _initialLimit,
      // Pull-to-refresh always fetches the newest first page from the top,
      // then prepends only comments we have not already loaded.
      lastCreatedAt: null,
    );

    if (result is! DataSuccess) {
      return false;
    }

    final latestComments = result.data ?? [];
    if (latestComments.isEmpty) {
      return true;
    }

    final existingIds = _comments.map((comment) => comment.id).toSet();
    final uniqueNewComments = latestComments
        .where((comment) => !existingIds.contains(comment.id))
        .toList();

    if (uniqueNewComments.isEmpty) {
      return true;
    }

    // Keep the existing list and replies in place, then prepend only the
    // fresh top-level comments returned by pull-to-refresh. Highlighted
    // comment de-duplication still happens at the post-detail display layer.
    _comments = [...uniqueNewComments, ..._comments];

    final authorIds =
        uniqueNewComments.map((comment) => comment.authorId).toSet().toList();
    if (authorIds.isNotEmpty) {
      final authorsResult = await _postRepository.getAuthorsByIds(authorIds);
      if (authorsResult is DataSuccess) {
        _authors.addAll(authorsResult.data ?? {});
      }
    }

    notifyListeners();
    return true;
  }

  Future<void> loadMoreIfNeeded(int currentIndex) async {
    final remainingComments = _comments.length - currentIndex;
    if (remainingComments <= _loadMoreThreshold &&
        _hasMore &&
        !_isLoadingMore) {
      await loadMoreComments();
    }
  }

  Future<void> loadMoreComments() async {
    if (!_hasMore || _isLoadingMore || _isLoading) return;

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
        final authorsResult = await _postRepository.getAuthorsByIds(authorIds);
        if (authorsResult is DataSuccess) {
          _authors.addAll(authorsResult.data ?? {});
        }
      }
    }

    _isLoadingMore = false;
    notifyListeners();
  }

  Future<void> loadRepliesUntilFound(int parentCommentId, int replyId) async {
    while (true) {
      final replies = _replies[parentCommentId] ?? [];
      if (replies.any((reply) => reply.id == replyId)) {
        return;
      }

      final parentCommentIndex =
          _comments.indexWhere((comment) => comment.id == parentCommentId);
      if (parentCommentIndex == -1 ||
          !hasMoreRepliesFor(_comments[parentCommentIndex])) {
        return;
      }

      await loadReplies(parentCommentId);
    }
  }

  Future<void> loadReplies(int parentCommentId) async {
    if (_loadingReplies.contains(parentCommentId)) return;
    _loadingReplies.add(parentCommentId);
    notifyListeners();

    final existingReplies = _replies[parentCommentId] ?? [];
    DateTime? lastCreatedAt;
    if (existingReplies.isNotEmpty) {
      lastCreatedAt = existingReplies.last.createdAt;
    }

    final result = await _postRepository.getReplies(
      parentId: parentCommentId,
      limit: _repliesLimit,
      lastCreatedAt: lastCreatedAt,
    );

    if (result is DataSuccess) {
      final newReplies = result.data ?? [];
      final existingIds = existingReplies.map((r) => r.id).toSet();
      final uniqueNewReplies =
          newReplies.where((r) => !existingIds.contains(r.id)).toList();

      if (!_replies.containsKey(parentCommentId)) {
        _replies[parentCommentId] = [];
      }
      _replies[parentCommentId]!.addAll(uniqueNewReplies);
      _repliesHasMore[parentCommentId] = newReplies.length == _repliesLimit;

      final authorIds =
          uniqueNewReplies.map((r) => r.authorId).toSet().toList();
      if (authorIds.isNotEmpty) {
        final authorsResult = await _postRepository.getAuthorsByIds(authorIds);
        if (authorsResult is DataSuccess) {
          _authors.addAll(authorsResult.data ?? {});
        }
      }
    }

    _loadingReplies.remove(parentCommentId);
    notifyListeners();
  }

  void _insertNewComment(PostComment comment, int? parentId) {
    if (parentId != null) {
      if (!_replies.containsKey(parentId)) {
        _replies[parentId] = [];
      }
      _replies[parentId]!.insert(0, comment);

      final parentIndex = _comments.indexWhere((c) => c.id == parentId);
      if (parentIndex != -1) {
        _comments[parentIndex] = _comments[parentIndex].copyWith(
          repliesCount: _comments[parentIndex].repliesCount + 1,
        );
      }
    } else {
      _comments.insert(0, comment);
    }
  }

  Future<void> createComment({
    required PostComment optimisticComment,
    String? imagePath,
    PreparedStorageUploadSlot? preparedImageUploadSlot,
    int? parentId,
  }) async {
    final appUser = _authViewModel.appUser;
    if (appUser == null || appUser.id == null) {
      _errorMessage = ViewConstants.userNotFound;
      notifyListeners();
      return;
    }

    _authors[appUser.id!] = {
      'id': appUser.id,
      'name': appUser.name,
      'photo_url': appUser.photoUrl,
    };
    _insertNewComment(optimisticComment, parentId);
    notifyListeners();

    final createResult = await _postRepository.createComment(optimisticComment);

    if (createResult is DataFailed) {
      deleteComment(optimisticComment.id!, parentId: parentId);
      _errorMessage = createResult.error;
      notifyListeners();
      return;
    }

    if (createResult is DataSuccess) {
      final newCommentId = createResult.data!.id;
      if (newCommentId == null) return;

      List<PostMedia>? finalMediaUrls = optimisticComment.mediaUrls;

      if (imagePath != null) {
        final file = File(imagePath);
        if (await file.exists()) {
          final imageContentType = resolveMediaUploadContentType(
            filePath: imagePath,
            mediaType: AppConstants.mediaTypeImage,
          );
          final filePath = preparedImageUploadSlot?.filePath ??
              CommunityStoragePaths.commentDraftMedia(
                authId: appUser.authId,
                draftId: optimisticComment.id!.toString(),
              );

          PreparedStorageUpload? preparedUpload;
          if (preparedImageUploadSlot != null &&
              preparedImageUploadSlot.contentType == imageContentType) {
            final preparedUploadState =
                await preparedImageUploadSlot.reservationFuture;
            if (preparedUploadState is DataSuccess &&
                preparedUploadState.data != null) {
              preparedUpload = preparedUploadState.data;
            }
          }

          final uploadResult = await _storageRepository.uploadFile(
            bucket: AppConstants.communityStorageBucket,
            filePath: filePath,
            file: file,
            contentType: imageContentType,
            preparedUpload: preparedUpload,
          );

          if (uploadResult is DataSuccess) {
            final uploadedFilePath = uploadResult.data!;
            if (finalMediaUrls != null && finalMediaUrls.isNotEmpty) {
              finalMediaUrls[0] = finalMediaUrls[0].copyWith(
                url: uploadedFilePath,
                storage: AppConstants.mediaStorageR2,
              );
            } else {
              finalMediaUrls = [
                PostMedia(
                  url: uploadedFilePath,
                  storage: AppConstants.mediaStorageR2,
                )
              ];
            }

            await _postRepository.updateComment(
              newCommentId,
              {
                'media_urls': finalMediaUrls.map((e) => e.toJson()).toList(),
              },
            );
          } else if (uploadResult is DataFailed) {
            _errorMessage = uploadResult.error;
            notifyListeners();
          }
        }
      }

      final finalCommentResult =
          await _postRepository.getCommentById(newCommentId);

      PostComment finalComment;
      if (finalCommentResult is DataSuccess &&
          finalCommentResult.data != null) {
        finalComment = finalCommentResult.data!;
      } else {
        finalComment = createResult.data!.copyWith(
          isUploading: false,
          mediaUrls: finalMediaUrls,
          authorName: appUser.name,
          authorPhotoUrl: appUser.photoUrl,
        );
      }

      final fakeId = optimisticComment.id;
      final commentIndex = _comments.indexWhere((c) => c.id == fakeId);
      if (commentIndex != -1) {
        _comments[commentIndex] = finalComment;
      } else {
        for (final entry in _replies.entries) {
          final replyIndex = entry.value.indexWhere((r) => r.id == fakeId);
          if (replyIndex != -1) {
            entry.value[replyIndex] = finalComment;
            break;
          }
        }
      }

      final authorData = {
        'id': appUser.id,
        'name': appUser.name,
        'photo_url': appUser.photoUrl,
      };
      _authors[appUser.id!] = authorData;
      notifyListeners();
    }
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

  Future<void> toggleReplyLike(int parentCommentId, int replyId) async {
    final appUser = _authViewModel.appUser;
    if (appUser?.id == null) return;

    final replies = _replies[parentCommentId];
    if (replies == null) return;

    final replyIndex = replies.indexWhere((r) => r.id == replyId);
    if (replyIndex == -1) return;

    final reply = replies[replyIndex];
    final isLiked = reply.isLikedByMe;
    final oldLikesCount = reply.likesCount;

    if (isLiked) {
      replies[replyIndex] = reply.copyWith(
        likesCount: (oldLikesCount - 1).clamp(0, double.infinity).toInt(),
        isLikedByMe: false,
      );
    } else {
      replies[replyIndex] = reply.copyWith(
        likesCount: oldLikesCount + 1,
        isLikedByMe: true,
      );
    }
    notifyListeners();

    final result = isLiked
        ? await _postRepository.unlikeComment(replyId, appUser!.id!)
        : await _postRepository.likeComment(replyId, appUser!.id!);

    if (result is DataFailed) {
      replies[replyIndex] = reply.copyWith(
        likesCount: oldLikesCount,
        isLikedByMe: isLiked,
      );
      notifyListeners();
    }
  }

  Future<bool> deleteComment(int commentId, {int? parentId}) async {
    PostComment? deletedComment;
    int? commentIndex;
    List<PostComment>? parentReplies;
    int? replyIndex;

    if (parentId != null) {
      parentReplies = _replies[parentId];
      if (parentReplies != null) {
        replyIndex = parentReplies.indexWhere((r) => r.id == commentId);
        if (replyIndex != -1) {
          deletedComment = parentReplies[replyIndex];
          parentReplies.removeAt(replyIndex);

          final parentIndex = _comments.indexWhere((c) => c.id == parentId);
          if (parentIndex != -1) {
            _comments[parentIndex] = _comments[parentIndex].copyWith(
              repliesCount: (_comments[parentIndex].repliesCount - 1)
                  .clamp(0, double.infinity)
                  .toInt(),
            );
          }
        }
      }
    } else {
      commentIndex = _comments.indexWhere((c) => c.id == commentId);
      if (commentIndex != -1) {
        deletedComment = _comments[commentIndex];
        _comments.removeAt(commentIndex);
      }
    }

    notifyListeners();

    final result = await _postRepository.deleteComment(commentId);

    if (result is DataFailed && deletedComment != null) {
      if (parentId != null && parentReplies != null && replyIndex != null) {
        parentReplies.insert(replyIndex, deletedComment);
        final parentIndex = _comments.indexWhere((c) => c.id == parentId);
        if (parentIndex != -1) {
          _comments[parentIndex] = _comments[parentIndex].copyWith(
            repliesCount: _comments[parentIndex].repliesCount + 1,
          );
        }
      } else if (commentIndex != null) {
        _comments.insert(commentIndex, deletedComment);
      }
      notifyListeners();
    }

    return result is DataSuccess;
  }
}
