import '../core/constants/app_constants.dart';
import '../core/utils/enums.dart';
import 'storage_aware_media.dart';
import 'storage_upload_models.dart';

class PostMedia implements StorageAwareMedia {
  @override
  final String url;
  final int? height;
  final int? width;
  final String type;
  @override
  final String? storage;
  final String? thumbnailUrl;
  final int? thumbnailHeight;
  final int? thumbnailWidth;

  PostMedia({
    required this.url,
    this.height,
    this.width,
    this.type = AppConstants.mediaTypeImage,
    this.storage,
    this.thumbnailUrl,
    this.thumbnailHeight,
    this.thumbnailWidth,
  });

  bool get isImage => type == AppConstants.mediaTypeImage;
  bool get isVideo => type == AppConstants.mediaTypeVideo;
  PostMedia? get thumbnailMedia {
    final normalizedThumbnailUrl = thumbnailUrl?.trim();
    if (normalizedThumbnailUrl == null || normalizedThumbnailUrl.isEmpty) {
      return null;
    }

    return PostMedia(
      url: normalizedThumbnailUrl,
      height: thumbnailHeight,
      width: thumbnailWidth,
      type: AppConstants.mediaTypeImage,
      storage: storage,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      if (height != null) 'height': height,
      if (width != null) 'width': width,
      'type': type,
      if (storage != null) 'storage': storage,
      if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
      if (thumbnailHeight != null) 'thumbnail_height': thumbnailHeight,
      if (thumbnailWidth != null) 'thumbnail_width': thumbnailWidth,
    };
  }

  factory PostMedia.fromJson(dynamic json) {
    if (json is String) {
      return PostMedia(url: json);
    }
    final map = json as Map<String, dynamic>;
    return PostMedia(
      url: map['url'] as String,
      height: (map['height'] as num?)?.toInt(),
      width: (map['width'] as num?)?.toInt(),
      type: (map['type'] as String?) ?? AppConstants.mediaTypeImage,
      storage: map['storage'] as String?,
      thumbnailUrl: (map['thumbnail_url'] ?? map['thumbnailUrl']) as String?,
      thumbnailHeight:
          ((map['thumbnail_height'] ?? map['thumbnailHeight']) as num?)
              ?.toInt(),
      thumbnailWidth:
          ((map['thumbnail_width'] ?? map['thumbnailWidth']) as num?)?.toInt(),
    );
  }

  PostMedia copyWith({
    String? url,
    int? height,
    int? width,
    String? type,
    String? storage,
    String? thumbnailUrl,
    int? thumbnailHeight,
    int? thumbnailWidth,
  }) {
    return PostMedia(
      url: url ?? this.url,
      height: height ?? this.height,
      width: width ?? this.width,
      type: type ?? this.type,
      storage: storage ?? this.storage,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      thumbnailHeight: thumbnailHeight ?? this.thumbnailHeight,
      thumbnailWidth: thumbnailWidth ?? this.thumbnailWidth,
    );
  }
}

class PostMediaUpload {
  final String originalPath;
  final String localFilePath;
  final int? width;
  final int? height;
  final String type;
  final String? thumbnailLocalPath;
  final int? thumbnailHeight;
  final int? thumbnailWidth;
  final String? storageFilePath;
  final String? thumbnailStorageFilePath;
  final PreparedStorageUploadSlot? preparedUploadSlot;
  final PreparedStorageUploadSlot? preparedThumbnailUploadSlot;

  const PostMediaUpload({
    required this.originalPath,
    required this.localFilePath,
    this.width,
    this.height,
    required this.type,
    this.thumbnailLocalPath,
    this.thumbnailHeight,
    this.thumbnailWidth,
    this.storageFilePath,
    this.thumbnailStorageFilePath,
    this.preparedUploadSlot,
    this.preparedThumbnailUploadSlot,
  });

  bool get isImage => type == AppConstants.mediaTypeImage;
  bool get isVideo => type == AppConstants.mediaTypeVideo;

  PostMedia toLocalPostMedia() {
    return PostMedia(
      url: localFilePath,
      width: width,
      height: height,
      type: type,
      thumbnailUrl: thumbnailLocalPath,
      thumbnailHeight: thumbnailHeight,
      thumbnailWidth: thumbnailWidth,
    );
  }
}

class Post {
  final int? id;
  final int authorId;
  final String? authorName;
  final String? authorPhotoUrl;
  final UserTier authorTier;
  final String? title;
  final String content;
  final List<PostMedia>? mediaUrls;
  final int? topicId;
  final String? topicName;
  final String? topicSlug;
  final bool? topicIsOfficial;
  final PostStatus? status;
  final String? moderationNote;
  final DateTime? createdAt;
  final DateTime updatedAt;
  final int likesCount;
  final int commentsCount;
  final bool isLikedByMe;
  final int? locationId;
  final int? countryId;
  final String? locationCity;
  final String? locationCountry;
  final String? locationCountryCode;
  final bool isUploading;

  Post({
    this.id,
    required this.authorId,
    this.title,
    required this.content,
    this.mediaUrls,
    this.topicId,
    this.topicName,
    this.topicSlug,
    this.topicIsOfficial,
    this.status = PostStatus.approved,
    this.moderationNote,
    this.createdAt,
    required this.updatedAt,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.authorName,
    this.authorPhotoUrl,
    this.authorTier = UserTier.free,
    this.isLikedByMe = false,
    this.locationId,
    this.countryId,
    this.locationCity,
    this.locationCountry,
    this.locationCountryCode,
    this.isUploading = false,
  });

  String? get locationLabel {
    final city = locationCity?.trim();
    final country = locationCountry?.trim();
    final hasCity = city != null && city.isNotEmpty;
    final hasCountry = country != null && country.isNotEmpty;

    if (hasCity && hasCountry) {
      return '$city, $country';
    }
    if (hasCountry) {
      return country;
    }
    if (hasCity) {
      return city;
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'author_id': authorId,
      if (title != null) 'title': title,
      'content': content,
      if (mediaUrls != null)
        'media_urls': mediaUrls!.map((m) => m.toJson()).toList(),
      if (topicId != null) 'topic_id': topicId,
      if (status != null) 'post_status': status!.value,
      if (moderationNote != null) 'moderation_note': moderationNote,
      'updated_at': updatedAt.toUtc().toIso8601String(),
      if (locationId != null) 'location_id': locationId,
    };
  }

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id'] as int?,
      authorId: json['author_id'] as int,
      authorName: json['author_name'] as String?,
      authorPhotoUrl: json['author_avatar'] as String?,
      authorTier: UserTier.fromString(
        (json['author_tier'] as String?) ?? 'FREE',
      ),
      title: json['title'] as String?,
      content: json['content'] as String,
      mediaUrls: json['media_urls'] != null
          ? (json['media_urls'] as List)
              .map((item) => PostMedia.fromJson(item))
              .toList()
          : null,
      topicId: (json['topic_id'] as num?)?.toInt(),
      topicName: json['topic_name'] as String?,
      topicSlug: json['topic_slug'] as String?,
      topicIsOfficial: json['topic_is_official'] as bool?,
      status: json['post_status'] != null
          ? PostStatus.fromString(json['post_status'] as String)
          : null,
      moderationNote: json['moderation_note'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
      updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
      likesCount: json['likes_count'] as int? ?? 0,
      commentsCount: json['comments_count'] as int? ?? 0,
      isLikedByMe: json['is_liked_by_me'] as bool? ?? false,
      locationId: json['location_id'] as int?,
      countryId: _readLocationCountryId(json),
      locationCity: _readLocationCity(json),
      locationCountry: _readLocationCountry(json),
      locationCountryCode: _readLocationCountryCode(json),
    );
  }

  Post copyWith({
    int? id,
    int? authorId,
    String? authorName,
    String? authorPhotoUrl,
    UserTier? authorTier,
    String? title,
    String? content,
    List<PostMedia>? mediaUrls,
    int? topicId,
    String? topicName,
    String? topicSlug,
    bool? topicIsOfficial,
    PostStatus? status,
    String? moderationNote,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? likesCount,
    int? commentsCount,
    bool? isLikedByMe,
    int? locationId,
    int? countryId,
    String? locationCity,
    String? locationCountry,
    String? locationCountryCode,
    bool? isUploading,
  }) {
    return Post(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorPhotoUrl: authorPhotoUrl ?? this.authorPhotoUrl,
      authorTier: authorTier ?? this.authorTier,
      title: title ?? this.title,
      content: content ?? this.content,
      mediaUrls: mediaUrls ?? this.mediaUrls,
      topicId: topicId ?? this.topicId,
      topicName: topicName ?? this.topicName,
      topicSlug: topicSlug ?? this.topicSlug,
      topicIsOfficial: topicIsOfficial ?? this.topicIsOfficial,
      status: status ?? this.status,
      moderationNote: moderationNote ?? this.moderationNote,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      isLikedByMe: isLikedByMe ?? this.isLikedByMe,
      locationId: locationId ?? this.locationId,
      countryId: countryId ?? this.countryId,
      locationCity: locationCity ?? this.locationCity,
      locationCountry: locationCountry ?? this.locationCountry,
      locationCountryCode: locationCountryCode ?? this.locationCountryCode,
      isUploading: isUploading ?? this.isUploading,
    );
  }

  static int? _readInt(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) {
        return value.toInt();
      }
    }
    return null;
  }

  static String? _readTrimmedString(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }

  static String? _readLocationCity(Map<String, dynamic> json) {
    final direct = _readTrimmedString(json, ['location_city', 'city']);
    if (direct != null) {
      return direct;
    }

    final location = json['locations'];
    if (location is Map<String, dynamic>) {
      return _readTrimmedString(location, ['city']);
    }
    return null;
  }

  static int? _readLocationCountryId(Map<String, dynamic> json) {
    final direct = _readInt(json, ['country_id', 'location_country_id']);
    if (direct != null) {
      return direct;
    }

    final location = json['locations'];
    if (location is Map<String, dynamic>) {
      return _readInt(location, ['country_id']);
    }
    return null;
  }

  static String? _readLocationCountry(Map<String, dynamic> json) {
    final direct = _readTrimmedString(json, [
      'location_country',
      'country',
    ]);
    if (direct != null) {
      return direct;
    }

    final location = json['locations'];
    if (location is Map<String, dynamic>) {
      final countries = location['countries'];
      if (countries is Map<String, dynamic>) {
        return _readTrimmedString(countries, ['country']);
      }
    }
    return null;
  }

  static String? _readLocationCountryCode(Map<String, dynamic> json) {
    final direct = _readTrimmedString(json, [
      'location_country_code',
      'country_code',
      'iso2',
    ]);
    if (direct != null) {
      return direct;
    }

    final location = json['locations'];
    if (location is Map<String, dynamic>) {
      final countries = location['countries'];
      if (countries is Map<String, dynamic>) {
        return _readTrimmedString(countries, ['iso2', 'country_code']);
      }
    }
    return null;
  }
}

class ReportPostRequest {
  final int postId;
  final ReportReason reason;
  final String? description;

  const ReportPostRequest({
    required this.postId,
    required this.reason,
    this.description,
  });

  Map<String, dynamic> toJson({
    required int reporterUserId,
  }) {
    final normalizedDescription = description?.trim();
    return {
      'reporter_user_id': reporterUserId,
      'post_id': postId,
      'report_reason': reason.value,
      'report_details':
          normalizedDescription == null || normalizedDescription.isEmpty
              ? null
              : normalizedDescription,
    };
  }
}

class ReportUserRequest {
  final int reportedUserId;
  final ReportReason reason;
  final String? description;
  final int? relatedPostId;
  final int? relatedConversationId;

  const ReportUserRequest({
    required this.reportedUserId,
    required this.reason,
    this.description,
    this.relatedPostId,
    this.relatedConversationId,
  });

  Map<String, dynamic> toJson({
    required int reporterUserId,
  }) {
    final normalizedDescription = description?.trim();
    return {
      'reporter_user_id': reporterUserId,
      'reported_user_id': reportedUserId,
      'report_reason': reason.value,
      'report_details':
          normalizedDescription == null || normalizedDescription.isEmpty
              ? null
              : normalizedDescription,
      'related_post_id': relatedPostId,
      'related_conversation_id': relatedConversationId,
    };
  }
}

class PostLike {
  final int postId;
  final int userId;
  final DateTime? createdAt;

  PostLike({
    required this.postId,
    required this.userId,
    this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'post_id': postId,
      'user_id': userId,
    };
  }

  factory PostLike.fromJson(Map<String, dynamic> json) {
    return PostLike(
      postId: json['post_id'] as int,
      userId: json['user_id'] as int,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
    );
  }

  PostLike copyWith({
    int? postId,
    int? userId,
    DateTime? createdAt,
  }) {
    return PostLike(
      postId: postId ?? this.postId,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class PostComment {
  final int? id;
  final int postId;
  final int authorId;
  final String? authorName;
  final String? authorPhotoUrl;
  final UserTier authorTier;
  final int? parentId;
  final String content;
  final List<PostMedia>? mediaUrls;
  final DateTime? createdAt;
  final DateTime updatedAt;
  final int likesCount;
  final bool isLikedByMe;
  final int repliesCount;
  final bool isUploading;

  PostComment({
    this.id,
    required this.postId,
    required this.authorId,
    this.authorName,
    this.authorPhotoUrl,
    this.authorTier = UserTier.free,
    this.parentId,
    required this.content,
    this.mediaUrls,
    this.createdAt,
    required this.updatedAt,
    this.likesCount = 0,
    this.isLikedByMe = false,
    this.repliesCount = 0,
    this.isUploading = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'post_id': postId,
      'author_id': authorId,
      if (parentId != null) 'parent_id': parentId,
      'content': content,
      if (mediaUrls != null)
        'media_urls': mediaUrls!.map((media) => media.toJson()).toList(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory PostComment.fromJson(Map<String, dynamic> json) {
    return PostComment(
      id: json['id'] as int?,
      postId: json['post_id'] as int,
      authorId: json['author_id'] as int,
      authorName: json['author_name'] as String?,
      authorPhotoUrl: json['author_photo_url'] as String?,
      authorTier: UserTier.fromString(
        (json['author_tier'] as String?) ?? 'FREE',
      ),
      parentId: json['parent_id'] as int?,
      content: json['content'] as String,
      mediaUrls: json['media_urls'] != null
          ? (json['media_urls'] as List)
              .map((item) => PostMedia.fromJson(item))
              .toList()
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
      updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
      likesCount: json['likes_count'] as int? ?? 0,
      isLikedByMe: json['is_liked_by_me'] as bool? ?? false,
      repliesCount: json['replies_count'] as int? ?? 0,
    );
  }

  PostComment copyWith({
    int? id,
    int? postId,
    int? authorId,
    String? authorName,
    String? authorPhotoUrl,
    UserTier? authorTier,
    int? parentId,
    String? content,
    List<PostMedia>? mediaUrls,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? likesCount,
    bool? isLikedByMe,
    int? repliesCount,
    bool? isUploading,
  }) {
    return PostComment(
      id: id ?? this.id,
      postId: postId ?? this.postId,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorPhotoUrl: authorPhotoUrl ?? this.authorPhotoUrl,
      authorTier: authorTier ?? this.authorTier,
      parentId: parentId ?? this.parentId,
      content: content ?? this.content,
      mediaUrls: mediaUrls ?? this.mediaUrls,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      likesCount: likesCount ?? this.likesCount,
      isLikedByMe: isLikedByMe ?? this.isLikedByMe,
      repliesCount: repliesCount ?? this.repliesCount,
      isUploading: isUploading ?? this.isUploading,
    );
  }
}

class CommentLike {
  final int commentId;
  final int userId;
  final DateTime? createdAt;

  CommentLike({
    required this.commentId,
    required this.userId,
    this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'comment_id': commentId,
      'user_id': userId,
    };
  }

  factory CommentLike.fromJson(Map<String, dynamic> json) {
    return CommentLike(
      commentId: json['comment_id'] as int,
      userId: json['user_id'] as int,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
    );
  }

  CommentLike copyWith({
    int? commentId,
    int? userId,
    DateTime? createdAt,
  }) {
    return CommentLike(
      commentId: commentId ?? this.commentId,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
