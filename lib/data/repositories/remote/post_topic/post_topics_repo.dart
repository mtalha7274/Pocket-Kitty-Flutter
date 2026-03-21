import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/view_constants.dart';
import '../../../../core/resources/custom_exceptions.dart';
import '../../../../models/post_topic_model.dart';

class TopicsRemoteRepo {
  final SupabaseClient _supabase;

  TopicsRemoteRepo(this._supabase);

  Future<List<PostTopicModel>> getTopics() async {
    try {
      final response = await _supabase
          .from(AppConstants.topicsTable)
          .select()
          .eq('is_banned', false)
          .order('is_official', ascending: false)
          .order('post_count', ascending: false);

      return (response as List)
          .map((json) => PostTopicModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e, s) {
      throw CustomException(
        type: CustomExceptionType.postgrestRequest,
        message: ViewConstants.somethingWentWrong,
        error: e,
        stackTrace: s,
      );
    } catch (e, s) {
      throw CustomException(
        type: CustomExceptionType.postgrestRequest,
        message: ViewConstants.somethingWentWrong,
        error: e,
        stackTrace: s,
      );
    }
  }
}
