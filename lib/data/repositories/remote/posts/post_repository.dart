import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:pet_assistant/main.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/view_constants.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../core/utils/community_storage_paths.dart';
import '../../../../core/utils/enums.dart';
import '../../../../core/utils/media_upload_content_type.dart';
import '../../../../models/post_models.dart';
import '../../../../models/notifications_models.dart';
import '../../../../models/storage_upload_models.dart';
import '../../../../viewmodels/auth_view_model.dart';
import '../storage/storage_repository.dart';

class PostRepository {
  final SupabaseClient _supabase;
  final StorageRepository _storageRepository;

  PostRepository(this._supabase, this._storageRepository);

  int? get userId {
    final appUser = navigatorKey.currentContext?.read<AuthViewModel>().appUser;
    return appUser?.id;
  }

  Future<DataState<List<PostMedia>>> uploadPostMedia({
    required String authId,
    required int postId,
    required List<PostMediaUpload> mediaUploads,
  }) async {
    final uploadResults = await Future.wait(
      List.generate(
        mediaUploads.length,
        (index) => _uploadSinglePostMedia(
          authId: authId,
          postId: postId,
          mediaUpload: mediaUploads[index],
          order: index + 1,
        ),
      ),
    );

    final uploadedMedia = <PostMedia>[];
    final uploadedPathsToCleanup = <String>[];
    for (final uploadResult in uploadResults) {
      if (uploadResult is DataFailed) {
        await _cleanupUploadedPaths(uploadedPathsToCleanup);
        return DataFailed(
          uploadResult.error ?? ViewConstants.somethingWentWrong,
        );
      }

      final media = uploadResult.data;
      if (media != null) {
        uploadedMedia.add(media.media);
        uploadedPathsToCleanup.addAll(media.uploadedPaths);
      }
    }

    return DataSuccess(uploadedMedia);
  }

  Future<DataState<_UploadedPostMedia>> _uploadSinglePostMedia({
    required String authId,
    required int postId,
    required PostMediaUpload mediaUpload,
    required int order,
  }) async {
    final file = File(mediaUpload.localFilePath);
    if (!await file.exists()) {
      return const DataFailed(ViewConstants.somethingWentWrong);
    }

    final mediaFilePath = mediaUpload.storageFilePath ??
        CommunityStoragePaths.postMedia(
          authId: authId,
          postId: postId,
          order: order,
          sourcePath: mediaUpload.localFilePath,
          mediaType: mediaUpload.type,
        );

    final mediaUploadFuture = _uploadPreparedFile(
      bucket: AppConstants.communityStorageBucket,
      filePath: mediaFilePath,
      file: file,
      contentType: resolveMediaUploadContentType(
        filePath: mediaUpload.localFilePath,
        mediaType: mediaUpload.type,
      ),
      preparedSlot: mediaUpload.preparedUploadSlot,
    );

    Future<DataState<String>>? thumbnailUploadFuture;
    if (mediaUpload.isVideo) {
      final localThumbnailPath = mediaUpload.thumbnailLocalPath;
      if (localThumbnailPath == null) {
        return const DataFailed(ViewConstants.somethingWentWrong);
      }

      final thumbnailFile = File(localThumbnailPath);
      if (!await thumbnailFile.exists()) {
        return const DataFailed(ViewConstants.somethingWentWrong);
      }

      final thumbnailFilePath = mediaUpload.thumbnailStorageFilePath ??
          CommunityStoragePaths.postThumbnail(
            authId: authId,
            postId: postId,
            order: order,
            sourcePath: localThumbnailPath,
          );

      thumbnailUploadFuture = _uploadPreparedFile(
        bucket: AppConstants.communityStorageBucket,
        filePath: thumbnailFilePath,
        file: thumbnailFile,
        contentType: resolveMediaUploadContentType(
          filePath: localThumbnailPath,
          mediaType: AppConstants.mediaTypeImage,
        ),
        preparedSlot: mediaUpload.preparedThumbnailUploadSlot,
      );
    }

    final uploadFutures = <Future<DataState<String>>>[mediaUploadFuture];
    if (thumbnailUploadFuture != null) {
      uploadFutures.add(thumbnailUploadFuture);
    }

    final uploadResults = await Future.wait(uploadFutures);
    final mediaUploadResult = uploadResults.first;
    if (mediaUploadResult is DataFailed) {
      return DataFailed(
        mediaUploadResult.error ?? ViewConstants.somethingWentWrong,
      );
    }

    String? thumbnailPath;
    if (thumbnailUploadFuture != null) {
      final thumbnailUploadResult = uploadResults[1];
      if (thumbnailUploadResult is DataFailed) {
        return DataFailed(
          thumbnailUploadResult.error ?? ViewConstants.somethingWentWrong,
        );
      }
      thumbnailPath = thumbnailUploadResult.data;
    }

    return DataSuccess(
      _UploadedPostMedia(
        media: PostMedia(
          url: mediaUploadResult.data!,
          width: mediaUpload.width,
          height: mediaUpload.height,
          type: mediaUpload.type,
          storage: AppConstants.mediaStorageR2,
          thumbnailUrl: thumbnailPath,
          thumbnailHeight: mediaUpload.thumbnailHeight,
          thumbnailWidth: mediaUpload.thumbnailWidth,
        ),
        uploadedPaths: [
          mediaUploadResult.data!,
          if (thumbnailPath != null) thumbnailPath,
        ],
      ),
    );
  }

  Future<DataState<String>> _uploadPreparedFile({
    required String bucket,
    required String filePath,
    required File file,
    required String contentType,
    required PreparedStorageUploadSlot? preparedSlot,
  }) async {
    PreparedStorageUpload? preparedUpload;
    if (preparedSlot != null && preparedSlot.contentType == contentType) {
      final preparedUploadState = await preparedSlot.reservationFuture;
      if (preparedUploadState is DataSuccess &&
          preparedUploadState.data != null) {
        preparedUpload = preparedUploadState.data;
      }
    }

    return _storageRepository.uploadFile(
      bucket: bucket,
      filePath: filePath,
      file: file,
      contentType: contentType,
      preparedUpload: preparedUpload,
    );
  }

  Future<DataState<void>> deleteUploadedPostMedia(
    List<PostMedia> mediaItems,
  ) async {
    final paths = <String>{
      for (final media in mediaItems) media.url,
      for (final media in mediaItems)
        if (media.thumbnailUrl != null && media.thumbnailUrl!.trim().isNotEmpty)
          media.thumbnailUrl!,
    }.toList(growable: false);

    return _cleanupUploadedPaths(paths);
  }

  Future<DataState<void>> _cleanupUploadedPaths(List<String> paths) async {
    final normalizedPaths = paths
        .map((path) => path.trim())
        .where((path) => path.isNotEmpty)
        .toSet()
        .toList(growable: false);

    if (normalizedPaths.isEmpty) {
      return const DataSuccess(null);
    }

    return _storageRepository.deleteImages(
      bucket: AppConstants.communityStorageBucket,
      filePaths: normalizedPaths,
    );
  }

  Future<DataState<void>> _createNotification({
    required int recipientId,
    required NotificationType type,
    required String titleSuffix,
    required String body,
    Map<String, dynamic>? metadata,
  }) async {
    final context = navigatorKey.currentContext;
    if (context == null) return DataFailed('No context');
    final appUser = context.read<AuthViewModel>().appUser;
    if (appUser == null) return DataFailed('No user');
    if (appUser.id == recipientId) return DataFailed('Self notification');

    final notification = NotificationData(
      recipientId: recipientId,
      actorId: appUser.id,
      type: type,
      title: '${appUser.name} $titleSuffix',
      body: body,
      metadata: metadata,
    );

    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase
            .from(AppConstants.notificationsTable)
            .insert(notification.toJson());
      },
    );
  }

  Future<DataState<List<Post>>> getPosts({
    required int limit,
    DateTime? lastCreatedAt,
    int? topicId,
    String? topicSlug,
    int? authorId,
    int? cityId,
    int? countryId,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<Post>>(
      fetch: () async {
        var query = _supabase.from(AppConstants.postsFeedView).select();

        if (topicId != null) {
          query = query.eq('topic_id', topicId);
        } else if (topicSlug != null) {
          query = query.eq('topic_slug', topicSlug);
        }

        if (authorId != null) {
          query = query.eq('author_id', authorId);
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
        return _hydrateMissingPostLocations(posts);
      },
    );
  }

  Future<List<Post>> _hydrateMissingPostLocations(List<Post> posts) async {
    final missingLocationIds = posts
        .where((post) => post.locationId != null && post.locationLabel == null)
        .map((post) => post.locationId!)
        .toSet()
        .toList();

    if (missingLocationIds.isEmpty) {
      return posts;
    }

    try {
      final response = await _supabase
          .from(AppConstants.locationsTable)
          .select('id, city, country_id, countries(country, iso2)')
          .inFilter('id', missingLocationIds);

      final locationsById = <int, Map<String, dynamic>>{};
      for (final location in response as List) {
        final locationJson = location as Map<String, dynamic>;
        final locationId = (locationJson['id'] as num?)?.toInt();
        if (locationId != null) {
          locationsById[locationId] = locationJson;
        }
      }

      return posts.map((post) {
        final locationId = post.locationId;
        if (locationId == null || post.locationLabel != null) {
          return post;
        }

        final locationJson = locationsById[locationId];
        if (locationJson == null) {
          return post;
        }

        final countries = locationJson['countries'];
        final countryJson =
            countries is Map<String, dynamic> ? countries : null;

        return post.copyWith(
          countryId: (locationJson['country_id'] as num?)?.toInt(),
          locationCity: _trimmedString(locationJson['city']),
          locationCountry: _trimmedString(countryJson?['country']),
          locationCountryCode: _trimmedString(countryJson?['iso2']),
        );
      }).toList();
    } catch (_) {
      return posts;
    }
  }

  String? _trimmedString(Object? value) {
    if (value is! String) {
      return null;
    }

    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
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
                "*, users!posts_author_id_fkey(name, photo_url), post_likes(count), post_comments(count)")
            .single();

        final posts = await _hydrateMissingPostLocations([
          Post.fromJson(response),
        ]);
        return posts.first;
      },
    );
  }

  Future<DataState<Post>> getPostById(int postId) async {
    return await ErrorHandler.onNetworkRequest<Post>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.postsFeedView)
            .select()
            .eq('id', postId)
            .single();

        final posts = await _hydrateMissingPostLocations([
          Post.fromJson(response),
        ]);
        return posts.first;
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
                "*, users!posts_author_id_fkey(name, photo_url), post_likes(count), post_comments(count)")
            .single();

        final posts = await _hydrateMissingPostLocations([
          Post.fromJson(response),
        ]);
        return posts.first;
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

  Future<DataState<void>> hidePost(int postId) async {
    final currentUserId = userId;
    if (currentUserId == null) {
      return DataFailed(ViewConstants.userNotFound.tr());
    }

    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase.from(AppConstants.hiddenPostsTable).insert({
          'user_id': currentUserId,
          'post_id': postId,
        });
      },
    );
  }

  Future<DataState<void>> reportPost(ReportPostRequest request) async {
    final currentUserId = userId;
    if (currentUserId == null) {
      return DataFailed(ViewConstants.userNotFound.tr());
    }

    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        final payload = {
          ...request.toJson(reporterUserId: currentUserId),
          'created_at': DateTime.now().toUtc().toIso8601String(),
        };
        await _supabase.from(AppConstants.postReportsTable).upsert(
              payload,
              onConflict: 'reporter_user_id,post_id',
            );
      },
    );
  }

  Future<DataState<List<PostComment>>> getComments({
    required int postId,
    required int limit,
    DateTime? lastCreatedAt,
    DateTime? newerThanCreatedAt,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<PostComment>>(
      fetch: () async {
        var query = _supabase
            .from(AppConstants.postCommentsView)
            .select()
            .eq('post_id', postId)
            .filter('parent_id', 'is', null);

        // Pull-to-refresh uses the newer-than branch so we only fetch fresh
        // top-level comments without resetting older pagination state.
        if (newerThanCreatedAt != null) {
          query = query.gt('created_at', newerThanCreatedAt.toIso8601String());
        } else if (lastCreatedAt != null) {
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

  Future<DataState<PostComment>> getCommentById(int commentId) async {
    return await ErrorHandler.onNetworkRequest<PostComment>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.postCommentsView)
            .select()
            .eq('id', commentId)
            .single();

        return PostComment.fromJson(response);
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

        final createdComment = PostComment.fromJson(response);

        if (comment.parentId == null) {
          final postResponse = await _supabase
              .from(AppConstants.postsTable)
              .select('author_id')
              .eq('id', comment.postId)
              .single();

          final postAuthorId = postResponse['author_id'] as int;

          _createNotification(
            recipientId: postAuthorId,
            type: NotificationType.comment,
            titleSuffix: 'commented on your post',
            body: comment.content,
            metadata: {
              'post_id': comment.postId,
              'comment_id': createdComment.id,
            },
          );
        } else {
          final parentCommentResponse = await _supabase
              .from(AppConstants.postCommentsTable)
              .select('author_id')
              .eq('id', comment.parentId!)
              .single();

          final parentAuthorId = parentCommentResponse['author_id'] as int;

          _createNotification(
            recipientId: parentAuthorId,
            type: NotificationType.commentReply,
            titleSuffix: 'replied to your comment',
            body: comment.content,
            metadata: {
              'post_id': comment.postId,
              'comment_id': createdComment.id,
              'parent_comment_id': comment.parentId,
            },
          );
        }

        return createdComment;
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

        final postResponse = await _supabase
            .from(AppConstants.postsTable)
            .select('author_id, content')
            .eq('id', postId)
            .single();

        final postAuthorId = postResponse['author_id'] as int;
        final postContent = postResponse['content'] as String;

        _createNotification(
          recipientId: postAuthorId,
          type: NotificationType.postLike,
          titleSuffix: 'liked your post',
          body: postContent.length > 100
              ? '${postContent.substring(0, 100)}...'
              : postContent,
          metadata: {
            'post_id': postId,
          },
        );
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

        final commentResponse = await _supabase
            .from(AppConstants.postCommentsTable)
            .select('author_id, content, post_id, parent_id')
            .eq('id', commentId)
            .single();

        final commentAuthorId = commentResponse['author_id'] as int;
        final commentContent = commentResponse['content'] as String;
        final postId = commentResponse['post_id'] as int;
        final parentId = commentResponse['parent_id'] as int?;

        _createNotification(
          recipientId: commentAuthorId,
          type: NotificationType.commentLike,
          // Replies get their own notification copy instead of reusing the
          // top-level comment title.
          titleSuffix:
              parentId != null ? 'liked your reply' : 'liked your comment',
          body: commentContent.length > 100
              ? '${commentContent.substring(0, 100)}...'
              : commentContent,
          metadata: {
            'post_id': postId,
            'comment_id': commentId,
            if (parentId != null) 'parent_comment_id': parentId,
          },
        );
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

class _UploadedPostMedia {
  const _UploadedPostMedia({
    required this.media,
    required this.uploadedPaths,
  });

  final PostMedia media;
  final List<String> uploadedPaths;
}
