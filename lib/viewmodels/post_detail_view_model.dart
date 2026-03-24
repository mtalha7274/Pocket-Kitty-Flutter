import 'package:flutter/foundation.dart';

import '../core/resources/data_state.dart';
import '../core/utils/enums.dart';
import '../data/repositories/local/location/location_repo_local.dart';
import '../data/repositories/local/posts/topics_local_repo.dart';
import '../data/repositories/remote/posts/post_repository.dart';
import '../data/repositories/remote/post_topic/post_topics_repo.dart';
import '../data/repositories/remote/storage/storage_repository.dart';
import '../models/post_models.dart';
import 'auth_view_model.dart';
import 'comments_view_model.dart';
import 'community_feed_view_model.dart';

class PostDetailViewModel extends ChangeNotifier {
  final PostRepository _postRepository;
  final AuthViewModel _authViewModel;
  final int postId;
  final NotificationType notificationType;
  final int? targetCommentId;
  final int? parentCommentId;

  late final CommentsViewModel commentsViewModel;
  late final CommunityFeedViewModel feedViewModel;
  final bool _ownsFeedViewModel;

  bool _isLoadingPost = true;
  bool _isLoadingInitialData = false;
  bool _isLoadingHighlightedComment = false;
  bool _isTogglingHighlightedLike = false;
  bool _isRefreshingContent = false;
  bool _isDisposed = false;
  PostComment? _highlightedComment;
  PostComment? _highlightedReply;
  int? _highlightedParentCommentId;

  PostDetailViewModel({
    required PostRepository postRepository,
    required StorageRepository storageRepository,
    required AuthViewModel authViewModel,
    required LocationRepoLocal locationRepoLocal,
    required TopicsLocalRepo topicsLocalRepo,
    required TopicsRemoteRepo topicsRemoteRepo,
    required this.postId,
    required this.notificationType,
    this.targetCommentId,
    this.parentCommentId,
    Post? initialPost,
    CommunityFeedViewModel? feedViewModel,
  })  : _postRepository = postRepository,
        _authViewModel = authViewModel,
        _ownsFeedViewModel = feedViewModel == null {
    commentsViewModel = CommentsViewModel(
      postRepository,
      authViewModel,
      storageRepository,
      postId,
    );
    this.feedViewModel = feedViewModel ??
        CommunityFeedViewModel(
          postRepository,
          locationRepoLocal,
          topicsLocalRepo,
          topicsRemoteRepo,
        );

    _pendingInitialPost = initialPost;

    commentsViewModel.addListener(_onChildUpdated);
    this.feedViewModel.addListener(_onChildUpdated);
  }

  Post? _pendingInitialPost;

  bool get isLoadingPost => _isLoadingPost;
  bool get isLoadingInitialData => _isLoadingInitialData;
  bool get isLoadingHighlightedComment => _isLoadingHighlightedComment;
  bool get hasHighlightedComment => _highlightedComment != null;
  bool get expectsHighlightedComment => _shouldLoadHighlightedComment;
  PostComment? get highlightedComment => _highlightedComment;
  PostComment? get highlightedReply => _highlightedReply;
  Post? get post => feedViewModel.getPostById(postId);

  bool get _shouldLoadHighlightedComment {
    return targetCommentId != null &&
        (notificationType == NotificationType.comment ||
            notificationType == NotificationType.commentLike ||
            notificationType == NotificationType.commentReply);
  }

  List<PostComment> get commentsForDisplay {
    final highlightedCommentId = _highlightedComment?.id;
    if (highlightedCommentId == null) {
      return commentsViewModel.comments;
    }

    return commentsViewModel.comments
        .where((comment) => comment.id != highlightedCommentId)
        .toList();
  }

  List<PostComment> filteredRepliesForComment(int parentCommentId) {
    final replies = commentsViewModel.getRepliesForComment(parentCommentId);
    final highlightedReplyId = _highlightedParentCommentId == parentCommentId
        ? _highlightedReply?.id
        : null;
    if (highlightedReplyId == null) {
      return replies;
    }

    return replies.where((reply) => reply.id != highlightedReplyId).toList();
  }

  PostComment? highlightedReplyForComment(int parentCommentId) {
    if (_highlightedParentCommentId != parentCommentId) {
      return null;
    }

    return _highlightedReply;
  }

  Future<void> loadInitialData() async {
    if (_isLoadingInitialData) return;

    if (_pendingInitialPost != null) {
      feedViewModel.upsertPost(_pendingInitialPost!);
      _pendingInitialPost = null;
    }

    _isLoadingInitialData = true;
    _notifySafely();

    final futures = <Future<void>>[
      _loadPost(),
      commentsViewModel.loadComments(refresh: true),
    ];

    await Future.wait(futures);
    if (_isDisposed) return;

    if (_shouldLoadHighlightedComment) {
      // Load the highlighted target after the initial comments refresh so the
      // reply-notification preload does not get cleared by the refresh reset.
      await _loadHighlightedComment();
      if (_isDisposed) return;
    }

    _isLoadingInitialData = false;
    _notifySafely();
  }

  Future<void> _loadPost() async {
    final result = await _postRepository.getPostById(postId);
    if (_isDisposed) return;

    if (result is DataSuccess && result.data != null) {
      feedViewModel.upsertPost(result.data!);
    }

    _isLoadingPost = false;
    _notifySafely();
  }

  Future<void> _loadHighlightedComment() async {
    final commentId = targetCommentId;
    if (commentId == null) return;

    _isLoadingHighlightedComment = true;
    _notifySafely();

    final result = await _postRepository.getCommentById(commentId);
    if (_isDisposed) return;

    if (result is DataSuccess && result.data != null) {
      final targetComment = result.data!;

      if (targetComment.parentId != null) {
        // Reply notifications pin the parent comment and highlight the reply
        // inside that thread instead of treating the reply as a top-level item.
        _highlightedReply = targetComment;
        _highlightedParentCommentId = targetComment.parentId;

        final parentResult =
            await _postRepository.getCommentById(targetComment.parentId!);
        if (_isDisposed) return;

        final authorIds = <int>{targetComment.authorId};
        if (parentResult is DataSuccess && parentResult.data != null) {
          _highlightedComment = parentResult.data;
          authorIds.add(parentResult.data!.authorId);
        }

        final authorsResult =
            await _postRepository.getAuthorsByIds(authorIds.toList());
        if (_isDisposed) return;

        if (authorsResult is DataSuccess) {
          commentsViewModel.cacheAuthors(authorsResult.data ?? {});
        }

        if (_highlightedParentCommentId != null) {
          await commentsViewModel.loadReplies(_highlightedParentCommentId!);
          if (_isDisposed) return;
        }
      } else {
        // Top-level comment notifications keep the existing pinned-comment flow.
        _highlightedComment = targetComment;
        _highlightedReply = null;
        _highlightedParentCommentId = null;

        final authorsResult =
            await _postRepository.getAuthorsByIds([targetComment.authorId]);
        if (_isDisposed) return;

        if (authorsResult is DataSuccess) {
          commentsViewModel.cacheAuthors(authorsResult.data ?? {});
        }
      }
    }

    _isLoadingHighlightedComment = false;
    _notifySafely();
  }

  Future<void> toggleHighlightedCommentLike() async {
    final comment = _highlightedComment;
    final commentId = comment?.id;
    final userId = _authViewModel.appUser?.id;

    if (_isTogglingHighlightedLike || comment == null) return;
    if (commentId == null || userId == null) return;

    _isTogglingHighlightedLike = true;

    final oldComment = comment;
    final updatedComment = oldComment.copyWith(
      isLikedByMe: !oldComment.isLikedByMe,
      likesCount: oldComment.isLikedByMe
          ? (oldComment.likesCount - 1).clamp(0, double.infinity).toInt()
          : oldComment.likesCount + 1,
    );

    _highlightedComment = updatedComment;
    commentsViewModel.updateLoadedComment(updatedComment);
    _notifySafely();

    final result = oldComment.isLikedByMe
        ? await _postRepository.unlikeComment(commentId, userId)
        : await _postRepository.likeComment(commentId, userId);
    if (_isDisposed) return;

    if (result is DataFailed) {
      _highlightedComment = oldComment;
      commentsViewModel.updateLoadedComment(oldComment);
      _notifySafely();
    }

    _isTogglingHighlightedLike = false;
  }

  Future<bool> refreshContentSilently() async {
    if (_isRefreshingContent) return true;

    _isRefreshingContent = true;
    try {
      var didSucceed = false;

      final postResult = await _postRepository.getPostById(postId);
      if (_isDisposed) return false;

      if (postResult is DataSuccess && postResult.data != null) {
        final updatedPost = postResult.data!;

        // Keep the detail screen and the feed item in sync without triggering
        // any full feed reload or loading state.
        if (feedViewModel.getPostById(postId) != null) {
          feedViewModel.updatePostInFeed(updatedPost);
        } else {
          feedViewModel.upsertPost(updatedPost);
        }
        didSucceed = true;
      }

      final didRefreshComments = await commentsViewModel.refreshNewComments();
      if (_isDisposed) return false;

      return didSucceed || didRefreshComments;
    } finally {
      _isRefreshingContent = false;
    }
  }

  void clearHighlightedComment(int commentId) {
    var didChange = false;

    if (_highlightedComment?.id == commentId) {
      _highlightedComment = null;
      didChange = true;
    }

    if (_highlightedReply?.id == commentId) {
      _highlightedReply = null;
      didChange = true;
    }

    if (_highlightedParentCommentId == commentId) {
      _highlightedReply = null;
      _highlightedParentCommentId = null;
      didChange = true;
    }

    if (didChange) {
      _notifySafely();
    }
  }

  void _onChildUpdated() {
    _syncHighlightedCommentFromLoadedData();
    _notifySafely();
  }

  void _syncHighlightedCommentFromLoadedData() {
    final highlightedCommentId = _highlightedComment?.id;
    if (highlightedCommentId != null) {
      final loadedComment = commentsViewModel.findLoadedCommentById(
        highlightedCommentId,
      );

      if (loadedComment != null) {
        _highlightedComment = loadedComment;
      }
    }

    final highlightedReplyId = _highlightedReply?.id;
    if (highlightedReplyId != null) {
      final loadedReply = commentsViewModel.findLoadedCommentById(
        highlightedReplyId,
      );

      if (loadedReply != null) {
        _highlightedReply = loadedReply;
      }
    }
  }

  void _notifySafely() {
    if (_isDisposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    commentsViewModel.removeListener(_onChildUpdated);
    feedViewModel.removeListener(_onChildUpdated);
    commentsViewModel.dispose();
    if (_ownsFeedViewModel) {
      feedViewModel.dispose();
    }
    super.dispose();
  }
}
