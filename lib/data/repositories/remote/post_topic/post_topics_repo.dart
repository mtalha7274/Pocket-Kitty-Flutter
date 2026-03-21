import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../models/post_topic_model.dart';

class TopicsRemoteRepo {
  final SupabaseClient _supabase;

  TopicsRemoteRepo(this._supabase);

  Future<DataState<List<PostTopicModel>>> getTopics() async {
    return await ErrorHandler.onNetworkRequest<List<PostTopicModel>>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.topicsTable)
            .select()
            .eq('is_banned', false)
            .order('is_official', ascending: false)
            .order('post_count', ascending: false);

        return (response as List)
            .map(
                (json) => PostTopicModel.fromJson(json as Map<String, dynamic>))
            .toList();
      },
    );
  }

  Future<DataState<bool>> topicExistsBySlug(String slug) async {
    return await ErrorHandler.onNetworkRequest<bool>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.topicsTable)
            .select('id')
            .eq('slug', slug)
            .limit(1)
            .maybeSingle();

        return response != null;
      },
    );
  }

  Future<DataState<PostTopicModel>> createTopic({
    required String name,
    required String slug,
    String? description,
  }) async {
    return await ErrorHandler.onNetworkRequest<PostTopicModel>(
      fetch: () async {
        final payload = <String, dynamic>{
          'name': name,
          'slug': slug,
          'is_official': false,
          'is_banned': false,
        };
        if (description != null && description.trim().isNotEmpty) {
          payload['description'] = description.trim();
        }

        final response = await _supabase
            .from(AppConstants.topicsTable)
            .insert(payload)
            .select()
            .single();

        return PostTopicModel.fromJson(Map<String, dynamic>.from(response));
      },
    );
  }
}
