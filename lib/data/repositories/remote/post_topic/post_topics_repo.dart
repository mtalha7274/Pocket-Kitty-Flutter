import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../models/post_topic_model.dart';

class TopicsRemoteRepo {
  final SupabaseClient _supabase;
  static const int searchPageSize = 20;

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

  Future<DataState<List<PostTopicModel>>> getTrendingTopics() async {
    return await ErrorHandler.onNetworkRequest<List<PostTopicModel>>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.topicsTable)
            .select()
            .eq('is_banned', false)
            .order('post_count', ascending: false)
            .limit(10);

        return (response as List)
            .map(
              (json) => PostTopicModel.fromJson(json as Map<String, dynamic>),
            )
            .toList();
      },
    );
  }

  Future<DataState<List<PostTopicModel>>> searchTopics({
    required String query,
    int? cursorPostCount,
    DateTime? cursorCreatedAt,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<PostTopicModel>>(
      fetch: () async {
        final searchQuery = query.trim();
        if (searchQuery.isEmpty) {
          return <PostTopicModel>[];
        }

        var request = _supabase
            .from(AppConstants.topicsTable)
            .select()
            .eq('is_banned', false)
            .ilike('name', '%$searchQuery%');

        if (cursorPostCount != null && cursorCreatedAt != null) {
          final cursorCreatedAtValue =
              cursorCreatedAt.toUtc().toIso8601String();
          request = request.or(
            'post_count.lt.$cursorPostCount,'
            'and(post_count.eq.$cursorPostCount,created_at.lt.$cursorCreatedAtValue)',
          );
        }

        final response = await request
            .order('post_count', ascending: false)
            .order('created_at', ascending: false)
            .limit(searchPageSize);

        return (response as List)
            .map(
              (json) => PostTopicModel.fromJson(json as Map<String, dynamic>),
            )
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

  Future<DataState<PostTopicModel>> createTopic(PostTopicModel topic) async {
    return await ErrorHandler.onNetworkRequest<PostTopicModel>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.topicsTable)
            .insert(topic.toJson())
            .select()
            .single();

        return PostTopicModel.fromJson(Map<String, dynamic>.from(response));
      },
    );
  }
}
