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
  bool _isDisposed = false;
  PostComment? _highlightedComment;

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
    final highlightedCommentId = _highlightedComment?.id;
    if (highlightedCommentId == null) {
      return replies;
    }

    return replies.where((reply) => reply.id != highlightedCommentId).toList();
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

    if (_shouldLoadHighlightedComment) {
      futures.add(_loadHighlightedComment());
    }

    await Future.wait(futures);
    if (_isDisposed) return;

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
      _highlightedComment = result.data;

      final authorsResult =
          await _postRepository.getAuthorsByIds([result.data!.authorId]);
      if (_isDisposed) return;

      if (authorsResult is DataSuccess) {
        commentsViewModel.cacheAuthors(authorsResult.data ?? {});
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

  void clearHighlightedComment(int commentId) {
    if (_highlightedComment?.id != commentId) return;
    _highlightedComment = null;
    _notifySafely();
  }

  void _onChildUpdated() {
    _syncHighlightedCommentFromLoadedData();
    _notifySafely();
  }

  void _syncHighlightedCommentFromLoadedData() {
    final highlightedCommentId = _highlightedComment?.id;
    if (highlightedCommentId == null) return;

    final loadedComment = commentsViewModel.findLoadedCommentById(
      highlightedCommentId,
    );

    if (loadedComment != null) {
      _highlightedComment = loadedComment;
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
