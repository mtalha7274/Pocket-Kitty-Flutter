import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pet_assistant/main.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_compress/video_compress.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/view_constants.dart';
import '../../../../core/resources/custom_exceptions.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../core/utils/enums.dart';
import '../../../../models/post_models.dart';
import '../../../../models/notifications_models.dart';
import '../../../../viewmodels/auth_view_model.dart';
import '../storage/storage_repository.dart';

class PostRepository {
  static const int _mediaGenerationRetryCount = 2;
  static const int _readyFilePollCount = 10;
  static const Duration _readyFilePollDelay = Duration(milliseconds: 250);

  final SupabaseClient _supabase;
  final StorageRepository _storageRepository;

  PostRepository(this._supabase, this._storageRepository);

  int? get userId {
    final appUser = navigatorKey.currentContext?.read<AuthViewModel>().appUser;
    return appUser?.id;
  }

  Future<DataState<PostMediaUpload>> prepareVideoForPost({
    required String videoPath,
    String? existingThumbnailPath,
  }) async {
    return await ErrorHandler.onNetworkRequest<PostMediaUpload>(
      fetch: () async {
        final originalVideoFile = File(videoPath);
        final mediaInfo = await VideoCompress.getMediaInfo(videoPath);
        final durationMs = (mediaInfo.duration ?? 0).toInt();

        if (durationMs > AppConstants.maxVideoDurationMs) {
          throw CustomException(
            type: CustomExceptionType.errorMessageFromServer,
            message: ViewConstants.videoTooLong,
          );
        }

        final compressedInfo = await _compressVideoSafely(videoPath);
        final compressedFile = await _resolveCompressedVideoFile(
          compressedInfo,
          originalVideoFile,
        );
        final thumbnailFile = await _resolveThumbnailFile(
          videoPath: videoPath,
          existingThumbnailPath: existingThumbnailPath,
        );

        final preparedVideoFile = await _copyToStableTempFile(
          sourceFile: compressedFile,
          prefix: 'post_video',
          fallbackExtension: '.mp4',
        );
        final preparedThumbnailFile = await _copyToStableTempFile(
          sourceFile: thumbnailFile,
          prefix: 'post_video_thumb',
          fallbackExtension: '.jpg',
        );

        unawaited(VideoCompress.deleteAllCache());

        return PostMediaUpload(
          originalPath: videoPath,
          localFilePath: preparedVideoFile.path,
          width: compressedInfo?.width?.toInt() ?? mediaInfo.width?.toInt(),
          height: compressedInfo?.height?.toInt() ?? mediaInfo.height?.toInt(),
          type: AppConstants.mediaTypeVideo,
          thumbnailLocalPath: preparedThumbnailFile.path,
        );
      },
    );
  }

  Future<DataState<String>> prepareVideoPreviewThumbnail({
    required String videoPath,
  }) async {
    return await ErrorHandler.onNetworkRequest<String>(
      fetch: () async {
        final thumbnailFile = await VideoCompress.getFileThumbnail(
          videoPath,
          quality: 70,
        );

        if (!thumbnailFile.existsSync()) {
          throw CustomException(
            type: CustomExceptionType.errorMessageFromServer,
            message: ViewConstants.somethingWentWrong,
          );
        }

        final persistedThumbnail = await _copyToStableTempFile(
          sourceFile: thumbnailFile,
          prefix: 'post_video_preview',
          fallbackExtension: '.jpg',
        );

        return persistedThumbnail.path;
      },
    );
  }

  Future<DataState<List<PostMedia>>> uploadPostMedia({
    required int postId,
    required List<PostMediaUpload> mediaUploads,
  }) async {
    final uploadedMedia = <PostMedia>[];
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    for (int index = 0; index < mediaUploads.length; index++) {
      final mediaUpload = mediaUploads[index];
      final file = File(mediaUpload.localFilePath);

      if (!await file.exists()) {
        return const DataFailed(ViewConstants.somethingWentWrong);
      }

      final mediaExtension =
          _normalizedExtension(mediaUpload.localFilePath, mediaUpload.type);
      final mediaFilePath =
          'posts/$postId/${timestamp}_${index + 1}$mediaExtension';
      final mediaUploadResult = await _storageRepository.uploadFile(
        bucket: AppConstants.communityStorageBucket,
        filePath: mediaFilePath,
        file: file,
        contentType: _contentTypeForExtension(mediaExtension, mediaUpload.type),
      );

      if (mediaUploadResult is DataFailed) {
        return DataFailed(
          mediaUploadResult.error ?? ViewConstants.somethingWentWrong,
        );
      }

      String? thumbnailPath;
      if (mediaUpload.isVideo) {
        final localThumbnailPath = mediaUpload.thumbnailLocalPath;
        if (localThumbnailPath == null) {
          return const DataFailed(ViewConstants.somethingWentWrong);
        }

        final thumbnailFile = File(localThumbnailPath);
        if (!await thumbnailFile.exists()) {
          return const DataFailed(ViewConstants.somethingWentWrong);
        }

        final thumbnailExtension = _normalizedExtension(
          localThumbnailPath,
          AppConstants.mediaTypeImage,
        );
        final uploadedThumbnailPath =
            'posts/$postId/${timestamp}_${index + 1}_thumbnail$thumbnailExtension';

        final thumbnailUploadResult = await _storageRepository.uploadFile(
          bucket: AppConstants.communityStorageBucket,
          filePath: uploadedThumbnailPath,
          file: thumbnailFile,
          contentType: _contentTypeForExtension(
            thumbnailExtension,
            AppConstants.mediaTypeImage,
          ),
        );

        if (thumbnailUploadResult is DataFailed) {
          return DataFailed(
            thumbnailUploadResult.error ?? ViewConstants.somethingWentWrong,
          );
        }

        thumbnailPath = thumbnailUploadResult.data;
      }

      uploadedMedia.add(
        PostMedia(
          url: mediaUploadResult.data!,
          width: mediaUpload.width,
          height: mediaUpload.height,
          type: mediaUpload.type,
          thumbnailUrl: thumbnailPath,
        ),
      );
    }

    return DataSuccess(uploadedMedia);
  }

  String _normalizedExtension(String filePath, String mediaType) {
    final extension = path.extension(filePath).toLowerCase();
    if (extension.isNotEmpty) {
      return extension;
    }

    return mediaType == AppConstants.mediaTypeVideo ? '.mp4' : '.webp';
  }

  String _contentTypeForExtension(String extension, String mediaType) {
    if (mediaType == AppConstants.mediaTypeVideo) {
      switch (extension) {
        case '.mov':
          return 'video/quicktime';
        case '.m4v':
          return 'video/x-m4v';
        case '.3gp':
          return 'video/3gpp';
        case '.avi':
          return 'video/x-msvideo';
        case '.mkv':
          return 'video/x-matroska';
        case '.webm':
          return 'video/webm';
        default:
          return 'video/mp4';
      }
    }

    switch (extension) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      default:
        return 'image/webp';
    }
  }

  Future<MediaInfo?> _compressVideoSafely(String videoPath) async {
    MediaInfo? compressedInfo;

    for (int attempt = 0; attempt < _mediaGenerationRetryCount; attempt++) {
      try {
        compressedInfo = await VideoCompress.compressVideo(
          videoPath,
          quality: VideoQuality.MediumQuality,
          deleteOrigin: false,
          includeAudio: true,
          frameRate: 30,
        );
      } catch (_) {
        compressedInfo = null;
      }

      final readyCompressedFile = await _waitForReadyFile(
        _fileFromMediaInfo(compressedInfo),
      );
      if (readyCompressedFile != null) {
        return compressedInfo;
      }

      await VideoCompress.deleteAllCache();
    }

    return compressedInfo;
  }

  Future<File> _resolveCompressedVideoFile(
    MediaInfo? compressedInfo,
    File originalVideoFile,
  ) async {
    final readyCompressedFile = await _waitForReadyFile(
      _fileFromMediaInfo(compressedInfo),
    );
    if (readyCompressedFile != null) {
      return readyCompressedFile;
    }

    final readyOriginalFile = await _waitForReadyFile(originalVideoFile);
    if (readyOriginalFile != null) {
      return readyOriginalFile;
    }

    throw CustomException(
      type: CustomExceptionType.errorMessageFromServer,
      message: ViewConstants.somethingWentWrong,
    );
  }

  Future<File> _resolveThumbnailFile({
    required String videoPath,
    String? existingThumbnailPath,
  }) async {
    if (existingThumbnailPath != null) {
      final readyExistingThumbnail = await _waitForReadyFile(
        File(existingThumbnailPath),
      );
      if (readyExistingThumbnail != null) {
        return readyExistingThumbnail;
      }
    }

    for (int attempt = 0; attempt < _mediaGenerationRetryCount; attempt++) {
      try {
        final generatedThumbnail = await VideoCompress.getFileThumbnail(
          videoPath,
          quality: 70,
        );
        final readyThumbnail = await _waitForReadyFile(generatedThumbnail);
        if (readyThumbnail != null) {
          return readyThumbnail;
        }
      } catch (_) {}

      await VideoCompress.deleteAllCache();
    }

    throw CustomException(
      type: CustomExceptionType.errorMessageFromServer,
      message: ViewConstants.somethingWentWrong,
    );
  }

  File? _fileFromMediaInfo(MediaInfo? mediaInfo) {
    final file = mediaInfo?.file;
    if (file != null) {
      return file;
    }

    final mediaPath = mediaInfo?.path;
    if (mediaPath == null || mediaPath.isEmpty) {
      return null;
    }

    return File(mediaPath);
  }

  Future<File?> _waitForReadyFile(File? file) async {
    if (file == null) return null;

    for (int attempt = 0; attempt < _readyFilePollCount; attempt++) {
      try {
        if (await file.exists() && await file.length() > 0) {
          return file;
        }
      } catch (_) {}

      if (attempt < _readyFilePollCount - 1) {
        await Future.delayed(_readyFilePollDelay);
      }
    }

    return null;
  }

  Future<File> _copyToStableTempFile({
    required File sourceFile,
    required String prefix,
    required String fallbackExtension,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final extension = path.extension(sourceFile.path).toLowerCase();
    final normalizedExtension =
        extension.isEmpty ? fallbackExtension : extension;
    final targetPath = path.join(
      tempDir.path,
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}$normalizedExtension',
    );

    return sourceFile.copy(targetPath);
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

  Future<DataState<Post>> getPostById(int postId) async {
    return await ErrorHandler.onNetworkRequest<Post>(
      fetch: () async {
        final response = await _supabase
            .from(AppConstants.postsFeedView)
            .select()
            .eq('id', postId)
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
          titleSuffix: 'liked your comment',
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
