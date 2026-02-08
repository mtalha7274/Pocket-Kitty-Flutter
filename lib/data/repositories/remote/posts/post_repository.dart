import 'package:pet_assistant/main.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../core/utils/enums.dart';
import '../../../../models/post_models.dart';
import '../../../../viewmodels/auth_view_model.dart';

class PostRepository {
  final SupabaseClient _supabase;

  PostRepository(this._supabase);

  int? get userId {
    final appUser = navigatorKey.currentContext?.read<AuthViewModel>().appUser;
    return appUser?.id;
  }

  Future<DataState<List<Post>>> getPosts({
    required int limit,
    DateTime? lastCreatedAt,
    PostTopic? topic,
    int? cityId,
    int? countryId,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<Post>>(
      fetch: () async {
        var query = _supabase.from(AppConstants.postsFeedView).select();

        if (topic != null) {
          query = query.eq('topic', topic.value);
        }

        if (cityId != null) {
          query = query.eq('location_id', cityId);
        } else if (countryId != null) {
          query = query.eq('country_id', countryId);
        }

        if (lastCreatedAt != null) {
          query = query.lt('created_at', lastCreatedAt.toIso8601String());
        }

        final response =
            await query.order('created_at', ascending: false).limit(limit);

        final List<Post> posts = (response as List)
            .map((json) => Post.fromJson(json as Map<String, dynamic>))
            .toList();
        return posts;
      },
    );
  }

  Future<DataState<Map<int, Map<String, dynamic>>>> getAuthorsByIds(
      List<int> authorIds) async {
    return await ErrorHandler.onNetworkRequest<Map<int, Map<String, dynamic>>>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.usersTable)
            .select('id, name, photo_url')
            .inFilter('id', authorIds);

        final Map<int, Map<String, dynamic>> authorsMap = {};
        for (var author in response as List) {
          final authorData = author as Map<String, dynamic>;
          authorsMap[authorData['id'] as int] = authorData;
        }
        return authorsMap;
      },
    );
  }

  Future<DataState<Post>> createPost(Post post) async {
    return await ErrorHandler.onNetworkRequest<Post>(
      fetch: () async {
        final postData = post.toJson();
        final response = await _supabase
            .from(AppConstants.postsTable)
            .insert(postData)
            .select(
                "*, users!community_posts_author_id_fkey(name, photo_url), post_likes(count), post_comments(count)")
            .single();

        return Post.fromJson(response);
      },
    );
  }

  Future<DataState<Post>> updatePost(
      int postId, Map<String, dynamic> updates) async {
    return await ErrorHandler.onNetworkRequest<Post>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.postsTable)
            .update(updates)
            .eq('id', postId)
            .select(
                "*, users!community_posts_author_id_fkey(name, photo_url), post_likes(count), post_comments(count)")
            .single();

        return Post.fromJson(response);
      },
    );
  }

  Future<DataState<void>> deletePost(int postId) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase.from(AppConstants.postsTable).delete().eq('id', postId);
      },
    );
  }

  Future<DataState<List<PostComment>>> getComments({
    required int postId,
    required int limit,
    DateTime? lastCreatedAt,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<PostComment>>(
      fetch: () async {
        var query = _supabase
            .from(AppConstants.postCommentsView)
            .select()
            .eq('post_id', postId)
            .filter('parent_id', 'is', null);

        if (lastCreatedAt != null) {
          query = query.lt('created_at', lastCreatedAt.toIso8601String());
        }

        final response =
            await query.order('created_at', ascending: false).limit(limit);

        final List<PostComment> comments = (response as List)
            .map((json) => PostComment.fromJson(json as Map<String, dynamic>))
            .toList();
        return comments;
      },
    );
  }

  Future<DataState<List<PostComment>>> getReplies({
    required int parentId,
    required int limit,
    DateTime? lastCreatedAt,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<PostComment>>(
      fetch: () async {
        var query = _supabase
            .from(AppConstants.postCommentsView)
            .select()
            .eq('parent_id', parentId);

        if (lastCreatedAt != null) {
          query = query.lt('created_at', lastCreatedAt.toIso8601String());
        }

        final response =
            await query.order('created_at', ascending: false).limit(limit);

        final List<PostComment> comments = (response as List)
            .map((json) => PostComment.fromJson(json as Map<String, dynamic>))
            .toList();
        return comments;
      },
    );
  }

  Future<DataState<PostComment>> createComment(PostComment comment) async {
    return await ErrorHandler.onNetworkRequest<PostComment>(
      fetch: () async {
        final commentData = comment.toJson();
        final response = await _supabase
            .from(AppConstants.postCommentsTable)
            .insert(commentData)
            .select()
            .single();

        return PostComment.fromJson(response);
      },
    );
  }

  Future<DataState<PostComment>> updateComment(
      int commentId, Map<String, dynamic> updates) async {
    return await ErrorHandler.onNetworkRequest<PostComment>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.postCommentsTable)
            .update(updates)
            .eq('id', commentId)
            .select()
            .single();

        return PostComment.fromJson(response);
      },
    );
  }

  Future<DataState<void>> deleteComment(int commentId) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase
            .from(AppConstants.postCommentsTable)
            .delete()
            .eq('id', commentId);
      },
    );
  }

  Future<DataState<void>> likePost(int postId, int userId) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase.from(AppConstants.postLikesTable).insert({
          'post_id': postId,
          'user_id': userId,
        });
      },
    );
  }

  Future<DataState<void>> unlikePost(int postId, int userId) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase
            .from(AppConstants.postLikesTable)
            .delete()
            .eq('post_id', postId)
            .eq('user_id', userId);
      },
    );
  }

  Future<DataState<void>> likeComment(int commentId, int userId) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase.from(AppConstants.commentLikesTable).insert({
          'comment_id': commentId,
          'user_id': userId,
        });
      },
    );
  }

  Future<DataState<void>> unlikeComment(int commentId, int userId) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase
            .from(AppConstants.commentLikesTable)
            .delete()
            .eq('comment_id', commentId)
            .eq('user_id', userId);
      },
    );
  }
}
