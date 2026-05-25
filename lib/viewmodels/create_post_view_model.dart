import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../core/constants/view_constants.dart';
import '../core/resources/data_state.dart';
import '../core/utils/enums.dart';
import '../models/post_topic_model.dart';
import '../data/repositories/local/posts/topics_local_repo.dart';
import '../data/repositories/remote/posts/post_repository.dart';
import '../data/repositories/remote/post_topic/post_topics_repo.dart';
import '../main.dart';
import '../models/post_models.dart';
import 'auth_view_model.dart';

class CreatePostViewModel extends ChangeNotifier {
  static const Object _unspecifiedLocationId = Object();

  final PostRepository _postRepository;
  final TopicsLocalRepo _topicsLocalRepo;
  final TopicsRemoteRepo _topicsRemoteRepo;

  bool _isCreating = false;
  bool _isTopicsLoading = false;
  double _progress = 0.0;
  String? _errorMessage;
  final List<PostTopicModel> _topics = [];
  PostTopicModel? _selectedTopic;
  Future<void>? _topicsLoadFuture;
  bool _hasTriggeredSilentTopicsRefresh = false;

  CreatePostViewModel(
    this._postRepository,
    this._topicsLocalRepo,
    this._topicsRemoteRepo,
  ) {
    _hydrateTopicsFromCache();
  }

  bool get isCreating => _isCreating;
  bool get isTopicsLoading => _isTopicsLoading;
  double get progress => _progress;
  String? get errorMessage => _errorMessage;
  List<PostTopicModel> get topics => List.unmodifiable(_topics);
  PostTopicModel? get selectedTopic => _selectedTopic;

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

    if (_topics.isEmpty) {
      _selectedTopic = null;
      _syncDefaultTopicFromRecentIfUnselected();
      return;
    }

    final selectedTopicId = _selectedTopic?.id;
    if (selectedTopicId == null) {
      _syncDefaultTopicFromRecentIfUnselected();
      return;
    }

    for (final topic in _topics) {
      if (topic.id == selectedTopicId) {
        _selectedTopic = topic;
        return;
      }
    }

    _selectedTopic = null;
    _syncDefaultTopicFromRecentIfUnselected();
  }

  bool _syncDefaultTopicFromRecentIfUnselected() {
    if (_selectedTopic != null) return false;
    final recent = _topicsLocalRepo.getRecentSelections();
    if (recent.isEmpty) return false;

    final topic = recent.first;
    if (_topics.isEmpty) {
      _selectedTopic = topic;
      return true;
    }

    final idx = _topics.indexWhere(
      (t) => (topic.id != null && t.id == topic.id) || t.slug == topic.slug,
    );
    if (idx != -1) {
      _selectedTopic = _topics[idx];
    } else {
      _topics.insert(0, topic);
      _selectedTopic = topic;
    }
    return true;
  }

  void applyDefaultTopicFromRecentIfNeeded() {
    if (_syncDefaultTopicFromRecentIfUnselected()) {
      notifyListeners();
    }
  }

  void setTopic(PostTopicModel topic) {
    if (_selectedTopic?.id == topic.id) {
      return;
    }

    _selectedTopic = topic;
    notifyListeners();
  }

  void mergeTopicFromSelection(PostTopicModel topic) {
    final idx = _topics.indexWhere((t) => t.id == topic.id);
    if (idx == -1) {
      _topics.insert(0, topic);
    } else {
      _topics[idx] = topic;
    }
    _selectedTopic = topic;
    notifyListeners();
    unawaited(_topicsLocalRepo.saveTopics(List<PostTopicModel>.from(_topics)));
  }

  Future<DataState<Post>> createPost({
    String? title,
    required String content,
    required List<PostMediaUpload> mediaUploads,
    PostTopicModel? topic,
    Object? locationId = _unspecifiedLocationId,
  }) async {
    _isCreating = true;
    _progress = 0.0;
    _errorMessage = null;
    notifyListeners();

    final appUser = navigatorKey.currentContext?.read<AuthViewModel>().appUser;
    if (appUser == null || appUser.id == null) {
      _isCreating = false;
      _errorMessage = ViewConstants.userNotFound;
      notifyListeners();
      return DataFailed(_errorMessage!);
    }

    _progress = 0.1;
    notifyListeners();

    final now = DateTime.now();
    final normalizedTitle = title?.trim();
    final selectedTopic = topic ?? _selectedTopic;
    final resolvedLocationId = identical(locationId, _unspecifiedLocationId)
        ? appUser.location?.id
        : locationId as int?;
    final post = Post(
      authorId: appUser.id!,
      authorTier: appUser.tier,
      title: (normalizedTitle == null || normalizedTitle.isEmpty)
          ? null
          : normalizedTitle,
      content: content,
      topicId: selectedTopic?.id,
      topicName: selectedTopic?.name,
      topicSlug: selectedTopic?.slug,
      topicIsOfficial: selectedTopic?.isOfficial,
      mediaUrls: null,
      status: AppConfig.debug ? PostStatus.approved : PostStatus.pendingAi,
      updatedAt: now,
      locationId: resolvedLocationId,
    );

    _progress = 0.3;
    notifyListeners();

    final result = await _postRepository.createPost(post);

    if (result is DataFailed) {
      _isCreating = false;
      _errorMessage = result.error;
      notifyListeners();
      return DataFailed(_errorMessage!);
    }

    if (result.data?.id == null) {
      _isCreating = false;
      _errorMessage = ViewConstants.somethingWentWrong;
      notifyListeners();
      return DataFailed(_errorMessage!);
    }

    final postId = result.data!.id!;

    if (mediaUploads.isNotEmpty) {
      _progress = 0.5;
      notifyListeners();

      final uploadResult = await _postRepository.uploadPostMedia(
        authId: appUser.authId,
        postId: postId,
        mediaUploads: mediaUploads,
      );

      if (uploadResult is DataFailed) {
        await _postRepository.deletePost(postId);
        _isCreating = false;
        _errorMessage = uploadResult.error;
        notifyListeners();
        return DataFailed(_errorMessage!);
      }

      final uploadedMedia = uploadResult.data ?? [];
      if (uploadedMedia.isNotEmpty) {
        _progress = 0.8;
        notifyListeners();

        final updateResult = await _postRepository.updatePost(
          postId,
          {
            'media_urls': uploadedMedia.map((media) => media.toJson()).toList(),
          },
        );

        _progress = 1.0;
        notifyListeners();
        _isCreating = false;

        if (updateResult is DataSuccess && updateResult.data != null) {
          notifyListeners();
          return DataSuccess(updateResult.data!);
        }

        await _postRepository.deleteUploadedPostMedia(uploadedMedia);
        await _postRepository.deletePost(postId);
        _errorMessage = updateResult.error;
        notifyListeners();
        return DataFailed(_errorMessage!);
      }
    }

    _progress = 1.0;
    _isCreating = false;
    notifyListeners();
    return result;
  }

  void reset() {
    _isCreating = false;
    _progress = 0.0;
    _errorMessage = null;
    _selectedTopic = null;
    _syncDefaultTopicFromRecentIfUnselected();
    notifyListeners();
  }
}
