import '../../data/repositories/local/location/location_repo_local.dart';
import '../../data/repositories/local/posts/topics_local_repo.dart';
import '../../data/repositories/remote/post_topic/post_topics_repo.dart';
import '../../data/repositories/remote/posts/post_repository.dart';
import '../../core/resources/data_state.dart';
import '../../data/repositories/remote/posts/user_repository.dart';
import '../../injection_container.dart';
import '../../models/post_models.dart';
import 'community_feed_view_model.dart';

class UserProfileViewModel {
  final int userId;
  final UserRepository _userRepository = sl<UserRepository>();
  late final CommunityFeedViewModel postsFeedViewModel = CommunityFeedViewModel(
    sl<PostRepository>(),
    _userRepository,
    sl<LocationRepoLocal>(),
    sl<TopicsLocalRepo>(),
    sl<TopicsRemoteRepo>(),
    hydrateTopicsOnInit: false,
  );

  UserProfileViewModel({required this.userId});

  List<Post> get userPosts => postsFeedViewModel.posts;
  bool get isLoadingPosts => postsFeedViewModel.isLoading;
  bool get isLoadingMorePosts => postsFeedViewModel.isLoadingMore;
  bool get hasMorePosts => postsFeedViewModel.hasMore;
  DateTime? get postsCursor => postsFeedViewModel.currentCursor;

  Future<DataState<UserProfileData>> fetchProfile() async {
    return await _userRepository.getUserProfile(userId);
  }

  Future<void> loadUserPosts() async {
    await postsFeedViewModel.loadPostsForAuthor(
      authorId: userId,
      refresh: true,
    );
  }

  Future<void> loadMoreUserPosts() async {
    if (userPosts.isEmpty) return;

    await postsFeedViewModel.loadMoreIfNeeded(userPosts.length - 10);
  }

  Future<void> refreshUserPosts() async {
    await postsFeedViewModel.loadNewPostsForAuthor(authorId: userId);
  }

  Future<DataState<void>> blockUser() async {
    return await _userRepository.blockUser(userId);
  }

  Future<DataState<void>> reportUser(ReportUserRequest request) async {
    return await _userRepository.reportUser(request);
  }

  void dispose() {
    postsFeedViewModel.dispose();
  }
}
