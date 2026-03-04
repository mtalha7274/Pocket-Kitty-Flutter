import '../../core/resources/data_state.dart';
import '../../data/repositories/remote/posts/user_repository.dart';
import '../../injection_container.dart';

class UserProfileViewModel {
  final UserRepository _userRepository = sl<UserRepository>();

  Future<DataState<UserProfileData>> fetchProfile(int userId) async {
    return await _userRepository.getUserProfile(userId);
  }
}
