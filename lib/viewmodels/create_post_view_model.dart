import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import '../../config/config.dart';
import '../../core/resources/data_state.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../models/post_models.dart';
import '../core/constants/view_constants.dart';
import '../core/utils/enums.dart';
import '../main.dart';
import 'auth_view_model.dart';

class CreatePostViewModel extends ChangeNotifier {
  final PostRepository _postRepository;

  bool _isCreating = false;
  double _progress = 0.0;
  String? _errorMessage;

  CreatePostViewModel(this._postRepository);

  bool get isCreating => _isCreating;
  double get progress => _progress;
  String? get errorMessage => _errorMessage;

  Future<DataState<PostMediaUpload>> prepareVideoForPost({
    required String videoPath,
    String? existingThumbnailPath,
  }) {
    return _postRepository.prepareVideoForPost(
      videoPath: videoPath,
      existingThumbnailPath: existingThumbnailPath,
    );
  }

  Future<DataState<String>> prepareVideoPreviewThumbnail({
    required String videoPath,
  }) {
    return _postRepository.prepareVideoPreviewThumbnail(videoPath: videoPath);
  }

  Future<DataState<Post>> createPost({
    String? title,
    required String content,
    required PostTopic topic,
    required List<PostMediaUpload> mediaUploads,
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
    final post = Post(
      authorId: appUser.id!,
      title: (normalizedTitle == null || normalizedTitle.isEmpty)
          ? null
          : normalizedTitle,
      content: content,
      topic: topic,
      mediaUrls: null,
      status: Config.debug ? PostStatus.approved : PostStatus.pendingAi,
      updatedAt: now,
      locationId: appUser.location?.id,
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
        postId: postId,
        mediaUploads: mediaUploads,
      );

      if (uploadResult is DataFailed) {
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
    notifyListeners();
  }
}
