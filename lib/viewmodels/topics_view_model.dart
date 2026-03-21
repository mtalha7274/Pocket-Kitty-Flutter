import 'package:easy_localization/easy_localization.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/view_constants.dart';
import '../core/resources/data_state.dart';
import '../core/utils/topic_slug_utils.dart';
import '../data/repositories/remote/post_topic/post_topics_repo.dart';
import '../injection_container.dart';
import '../models/post_topic_model.dart';
import 'auth_view_model.dart';

class TopicsViewModel {
  TopicsViewModel({
    TopicsRemoteRepo? topicsRepo,
    AuthViewModel? authViewModel,
  })  : _repo = topicsRepo ?? sl<TopicsRemoteRepo>(),
        _authViewModel = authViewModel;

  final TopicsRemoteRepo _repo;
  final AuthViewModel? _authViewModel;

  List<PostTopicModel> topics = [];
  bool isLoadingTopics = false;
  String? topicsLoadErrorKey;
  String? topicsLoadErrorText;

  Future<void> loadTopics({void Function()? onPhase}) async {
    isLoadingTopics = true;
    topicsLoadErrorKey = null;
    topicsLoadErrorText = null;
    onPhase?.call();

    final result = await _repo.getTopics();

    isLoadingTopics = false;

    if (result is DataSuccess<List<PostTopicModel>> && result.data != null) {
      topics
        ..clear()
        ..addAll(result.data!);
      topicsLoadErrorKey = null;
      topicsLoadErrorText = null;
    } else if (result is DataFailed<List<PostTopicModel>>) {
      topics.clear();
      topicsLoadErrorKey = null;
      topicsLoadErrorText = result.error;
    } else {
      topics.clear();
      topicsLoadErrorKey = ViewConstants.somethingWentWrong;
      topicsLoadErrorText = null;
    }

    onPhase?.call();
  }

  Future<DataState<bool>> topicExistsBySlug(String slug) {
    return _repo.topicExistsBySlug(slug);
  }

  List<PostTopicModel> filteredTopics(String searchQuery) {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) {
      return List<PostTopicModel>.from(topics);
    }
    return topics
        .where((t) => t.name.toLowerCase().contains(q))
        .toList(growable: false);
  }

  bool isSubmittingCreate = false;
  String? createNameError;
  String? createDescriptionError;

  void clearCreateFieldErrors() {
    createNameError = null;
    createDescriptionError = null;
  }

  bool validateCreateTopicInputs({
    required String nameRaw,
    required String descriptionRaw,
  }) {
    clearCreateFieldErrors();

    final name = nameRaw.trim();
    final description = descriptionRaw.trim();

    if (name.isEmpty) {
      createNameError = ViewConstants.topicNameRequired.tr();
      return false;
    }
    if (name.length > AppConstants.topicNameMaxLength) {
      createNameError = ViewConstants.topicNameTooLong.tr();
      return false;
    }
    if (description.length > AppConstants.topicDescriptionMaxLength) {
      createDescriptionError = ViewConstants.topicDescriptionTooLong.tr();
      return false;
    }

    final slug = topicSlugFromDisplayName(name);
    if (slug.isEmpty) {
      createNameError = ViewConstants.topicNameInvalidSlug.tr();
      return false;
    }

    return true;
  }

  Future<PostTopicModel?> createTopicSubmit({
    required String nameRaw,
    required String descriptionRaw,
    required void Function(String message) onToast,
    void Function()? onBusyChanged,
  }) async {
    if (!validateCreateTopicInputs(
      nameRaw: nameRaw,
      descriptionRaw: descriptionRaw,
    )) {
      onBusyChanged?.call();
      return null;
    }

    final name = nameRaw.trim();
    final description = descriptionRaw.trim();
    final slug = topicSlugFromDisplayName(name);

    isSubmittingCreate = true;
    clearCreateFieldErrors();
    onBusyChanged?.call();

    final existsResult = await _repo.topicExistsBySlug(slug);

    if (existsResult is DataFailed<bool>) {
      isSubmittingCreate = false;
      onBusyChanged?.call();
      onToast(existsResult.error ?? ViewConstants.somethingWentWrong.tr());
      return null;
    }

    if (existsResult is DataSuccess<bool> && existsResult.data == true) {
      isSubmittingCreate = false;
      createNameError = ViewConstants.topicAlreadyExists.tr();
      onBusyChanged?.call();
      return null;
    }

    final creatorId = _authViewModel?.appUser?.id;
    if (creatorId == null) {
      isSubmittingCreate = false;
      onBusyChanged?.call();
      onToast(ViewConstants.signInToApp.tr());
      return null;
    }

    final topic = PostTopicModel(
      name: name,
      slug: slug,
      description: description.isEmpty ? null : description,
      createdBy: creatorId,
    );

    final createResult = await _repo.createTopic(topic);

    isSubmittingCreate = false;
    onBusyChanged?.call();

    if (createResult is DataSuccess<PostTopicModel> &&
        createResult.data != null) {
      return createResult.data;
    }

    if (createResult is DataFailed<PostTopicModel>) {
      onToast(createResult.error ?? ViewConstants.somethingWentWrong.tr());
    }

    return null;
  }
}
