import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../config/config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/resources/data_state.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../data/repositories/remote/storage/storage_repository.dart';
import '../../models/post_models.dart';
import '../core/constants/view_constants.dart';
import '../core/utils/enums.dart';
import '../main.dart';
import 'auth_view_model.dart';

class CreatePostViewModel extends ChangeNotifier {
  final PostRepository _postRepository;
  final StorageRepository _storageRepository;

  bool _isCreating = false;
  double _progress = 0.0;
  String? _errorMessage;
  final Map<String, String> _compressedImages = {};

  CreatePostViewModel(this._postRepository, this._storageRepository);

  bool get isCreating => _isCreating;
  double get progress => _progress;
  String? get errorMessage => _errorMessage;
  Map<String, String> get compressedImages =>
      Map.unmodifiable(_compressedImages);

  Future<DataState<Post>> createPost({
    String? title,
    required String content,
    required PostTopic topic,
    required List<String> originalImagePaths,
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
      _errorMessage = 'Failed to create post';
      notifyListeners();
      return DataFailed(_errorMessage!);
    }

    final postId = result.data!.id!;
    List<String> mediaUrls = [];

    if (originalImagePaths.isNotEmpty) {
      final compressedFiles = <File>[];
      final filePaths = <String>[];
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      for (int i = 0; i < originalImagePaths.length; i++) {
        final originalPath = originalImagePaths[i];
        final compressedPath = _compressedImages[originalPath];

        if (compressedPath != null) {
          final file = File(compressedPath);
          if (await file.exists()) {
            final fileName = '${timestamp}_${i + 1}.webp';
            final filePath = 'posts/$postId/$fileName';
            compressedFiles.add(file);
            filePaths.add(filePath);
          }
        }
      }

      if (compressedFiles.isNotEmpty) {
        _progress = 0.5;
        notifyListeners();

        final uploadResult = await _storageRepository.uploadImages(
          bucket: AppConstants.communityStorageBucket,
          filePaths: filePaths,
          files: compressedFiles,
        );

        if (uploadResult is DataFailed) {
          _isCreating = false;
          _errorMessage = uploadResult.error;
          notifyListeners();
          return DataFailed(_errorMessage!);
        }

        if (uploadResult is DataSuccess) {
          mediaUrls = uploadResult.data!;
        }

        _progress = 0.8;
        notifyListeners();

        final updateResult = await _postRepository.updatePost(
          postId,
          {'media_urls': mediaUrls},
        );

        _progress = 1.0;
        notifyListeners();
        _isCreating = false;

        if (updateResult is DataSuccess && updateResult.data != null) {
          notifyListeners();
          return DataSuccess(updateResult.data!);
        } else {
          _errorMessage = updateResult.error;
          notifyListeners();
          return DataFailed(_errorMessage!);
        }
      }
    }

    _progress = 1.0;
    notifyListeners();
    _isCreating = false;

    if (result is DataFailed) {
      _errorMessage = result.error;
    }

    notifyListeners();
    return result;
  }

  void storeCompressedImage(String originalPath, String compressedPath) {
    _compressedImages[originalPath] = compressedPath;
    notifyListeners();
  }

  void removeCompressedImage(String originalPath) {
    _compressedImages.remove(originalPath);
    notifyListeners();
  }

  void reset() {
    _isCreating = false;
    _progress = 0.0;
    _errorMessage = null;
    _compressedImages.clear();
    notifyListeners();
  }
}
