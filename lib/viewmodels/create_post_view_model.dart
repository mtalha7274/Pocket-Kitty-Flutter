import 'package:flutter/foundation.dart';
import '../../config/config.dart';
import '../../core/resources/data_state.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../models/post_models.dart';
import '../core/constants/view_constants.dart';
import 'auth_view_model.dart';

class CreatePostViewModel extends ChangeNotifier {
  final PostRepository _postRepository;
  final AuthViewModel _authViewModel;

  bool _isCreating = false;
  double _progress = 0.0;
  String? _errorMessage;
  final Map<String, String> _compressedImages = {};

  CreatePostViewModel(this._postRepository, this._authViewModel);

  bool get isCreating => _isCreating;
  double get progress => _progress;
  String? get errorMessage => _errorMessage;
  Map<String, String> get compressedImages =>
      Map.unmodifiable(_compressedImages);

  Future<DataState<Post>> createPost({
    required String content,
    required PostTopic topic,
  }) async {
    _isCreating = true;
    _progress = 0.0;
    _errorMessage = null;
    notifyListeners();

    final appUser = _authViewModel.appUser;
    if (appUser == null || appUser.id == null) {
      _isCreating = false;
      _errorMessage = ViewConstants.userNotFound;
      notifyListeners();
      return DataFailed(_errorMessage!);
    }

    _progress = 0.3;
    notifyListeners();

    final now = DateTime.now();
    final post = Post(
      authorId: appUser.id!,
      content: content,
      topic: topic,
      status: Config.debug ? PostStatus.approved : PostStatus.pendingAi,
      updatedAt: now,
    );

    _progress = 0.6;
    notifyListeners();

    final result = await _postRepository.createPost(post);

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
