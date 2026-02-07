import 'package:easy_localization/easy_localization.dart';
import '../core/constants/view_constants.dart';

enum PostTopic {
  funnyAndCute,
  healthUpdate,
  diet,
  helpAndSupport,
  training,
  lostAndFound,
  adoptionAndRescue,
  memorial,
  petProducts,
  recommendations,
  others;

  String get value {
    switch (this) {
      case PostTopic.funnyAndCute:
        return 'FUNNY_AND_CUTE';
      case PostTopic.healthUpdate:
        return 'HEALTH_UPDATE';
      case PostTopic.diet:
        return 'DIET';
      case PostTopic.helpAndSupport:
        return 'HELP_AND_SUPPORT';
      case PostTopic.training:
        return 'TRAINING';
      case PostTopic.lostAndFound:
        return 'LOST_AND_FOUND';
      case PostTopic.adoptionAndRescue:
        return 'ADOPTION_AND_RESCUE';
      case PostTopic.memorial:
        return 'MEMORIAL';
      case PostTopic.petProducts:
        return 'PET_PRODUCTS';
      case PostTopic.recommendations:
        return 'RECOMMENDATIONS';
      case PostTopic.others:
        return 'OTHERS';
    }
  }

  static PostTopic fromString(String value) {
    switch (value.toUpperCase()) {
      case 'FUNNY_AND_CUTE':
        return PostTopic.funnyAndCute;
      case 'HEALTH_UPDATE':
        return PostTopic.healthUpdate;
      case 'DIET':
        return PostTopic.diet;
      case 'HELP_AND_SUPPORT':
        return PostTopic.helpAndSupport;
      case 'TRAINING':
        return PostTopic.training;
      case 'LOST_AND_FOUND':
        return PostTopic.lostAndFound;
      case 'ADOPTION_AND_RESCUE':
        return PostTopic.adoptionAndRescue;
      case 'MEMORIAL':
        return PostTopic.memorial;
      case 'PET_PRODUCTS':
        return PostTopic.petProducts;
      case 'RECOMMENDATIONS':
        return PostTopic.recommendations;
      case 'OTHERS':
        return PostTopic.others;
      default:
        return PostTopic.funnyAndCute;
    }
  }

  String getTranslationKey() {
    switch (this) {
      case PostTopic.funnyAndCute:
        return ViewConstants.funnyAndCute;
      case PostTopic.healthUpdate:
        return ViewConstants.healthUpdate;
      case PostTopic.diet:
        return ViewConstants.diet;
      case PostTopic.helpAndSupport:
        return ViewConstants.helpAndSupport;
      case PostTopic.training:
        return ViewConstants.training;
      case PostTopic.lostAndFound:
        return ViewConstants.lostAndFound;
      case PostTopic.adoptionAndRescue:
        return ViewConstants.adoptionAndRescue;
      case PostTopic.memorial:
        return ViewConstants.memorial;
      case PostTopic.petProducts:
        return ViewConstants.petProducts;
      case PostTopic.recommendations:
        return ViewConstants.recommendations;
      case PostTopic.others:
        return ViewConstants.otherTopics;
    }
  }

  String getLocalizedString() {
    return getTranslationKey().tr();
  }
}

enum PostStatus {
  pendingAi,
  approved,
  flaggedAdmin,
  rejected;

  String get value {
    switch (this) {
      case PostStatus.pendingAi:
        return 'PENDING_AI';
      case PostStatus.approved:
        return 'APPROVED';
      case PostStatus.flaggedAdmin:
        return 'FLAGGED_ADMIN';
      case PostStatus.rejected:
        return 'REJECTED';
    }
  }

  static PostStatus fromString(String value) {
    switch (value.toUpperCase()) {
      case 'PENDING_AI':
        return PostStatus.pendingAi;
      case 'APPROVED':
        return PostStatus.approved;
      case 'FLAGGED_ADMIN':
        return PostStatus.flaggedAdmin;
      case 'REJECTED':
        return PostStatus.rejected;
      default:
        return PostStatus.pendingAi;
    }
  }
}

class Post {
  final int? id;
  final int authorId;
  final String? authorName;
  final String? authorPhotoUrl;
  final String content;
  final List<String>? mediaUrls;
  final PostTopic topic;
  final PostStatus? status;
  final String? moderationNote;
  final DateTime? createdAt;
  final DateTime updatedAt;
  final int likesCount;
  final int commentsCount;
  final bool isLikedByMe;
  final int? locationId;

  Post({
    this.id,
    required this.authorId,
    required this.content,
    this.mediaUrls,
    required this.topic,
    this.status = PostStatus.pendingAi,
    this.moderationNote,
    this.createdAt,
    required this.updatedAt,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.authorName,
    this.authorPhotoUrl,
    this.isLikedByMe = false,
    this.locationId,
  });

  Map<String, dynamic> toJson() {
    return {
      'author_id': authorId,
      'content': content,
      if (mediaUrls != null) 'media_urls': mediaUrls,
      'topic': topic.value,
      if (status != null) 'status': status!.value,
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
      content: json['content'] as String,
      mediaUrls: json['media_urls'] != null
          ? List<String>.from(json['media_urls'] as List)
          : null,
      topic: PostTopic.fromString(json['topic'] as String? ?? 'FUNNY_AND_CUTE'),
      status: json['status'] != null
          ? PostStatus.fromString(json['status'] as String)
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
    );
  }

  Post copyWith({
    int? id,
    int? authorId,
    String? authorName,
    String? authorPhotoUrl,
    String? content,
    List<String>? mediaUrls,
    PostTopic? topic,
    PostStatus? status,
    String? moderationNote,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? likesCount,
    int? commentsCount,
    bool? isLikedByMe,
    int? locationId,
  }) {
    return Post(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorPhotoUrl: authorPhotoUrl ?? this.authorPhotoUrl,
      content: content ?? this.content,
      mediaUrls: mediaUrls ?? this.mediaUrls,
      topic: topic ?? this.topic,
      status: status ?? this.status,
      moderationNote: moderationNote ?? this.moderationNote,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      isLikedByMe: isLikedByMe ?? this.isLikedByMe,
      locationId: locationId ?? this.locationId,
    );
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
  final int? parentId;
  final String content;
  final List<String>? mediaUrls;
  final DateTime? createdAt;
  final DateTime updatedAt;
  final int likesCount;
  final bool isLikedByMe;
  final int repliesCount;

  PostComment({
    this.id,
    required this.postId,
    required this.authorId,
    this.authorName,
    this.authorPhotoUrl,
    this.parentId,
    required this.content,
    this.mediaUrls,
    this.createdAt,
    required this.updatedAt,
    this.likesCount = 0,
    this.isLikedByMe = false,
    this.repliesCount = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'post_id': postId,
      'author_id': authorId,
      if (parentId != null) 'parent_id': parentId,
      'content': content,
      if (mediaUrls != null) 'media_urls': mediaUrls,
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
      parentId: json['parent_id'] as int?,
      content: json['content'] as String,
      mediaUrls: json['media_urls'] != null
          ? List<String>.from(json['media_urls'] as List)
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
    int? parentId,
    String? content,
    List<String>? mediaUrls,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? likesCount,
    bool? isLikedByMe,
    int? repliesCount,
  }) {
    return PostComment(
      id: id ?? this.id,
      postId: postId ?? this.postId,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorPhotoUrl: authorPhotoUrl ?? this.authorPhotoUrl,
      parentId: parentId ?? this.parentId,
      content: content ?? this.content,
      mediaUrls: mediaUrls ?? this.mediaUrls,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      likesCount: likesCount ?? this.likesCount,
      isLikedByMe: isLikedByMe ?? this.isLikedByMe,
      repliesCount: repliesCount ?? this.repliesCount,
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
