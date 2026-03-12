import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../constants/view_constants.dart';

enum LoadingState {
  idle,
  fetching,
  fetched,
  error,
}

enum LocationType {
  city,
  country,
  worldwide,
}

enum PostTopic {
  funnyAndCute,
  story,
  healthUpdate,
  diet,
  helpAndSupport,
  training,
  lostAndFound,
  adoptionAndRescue,
  memorial,
  random,
  recommendations,
  others;

  String get value {
    switch (this) {
      case PostTopic.funnyAndCute:
        return 'FUNNY_AND_CUTE';
      case PostTopic.story:
        return 'STORY';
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
      case PostTopic.random:
        return 'RANDOM';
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
      case 'STORY':
        return PostTopic.story;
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
      case 'RANDOM':
        return PostTopic.random;
      case 'RECOMMENDATIONS':
        return PostTopic.recommendations;
      case 'OTHERS':
        return PostTopic.others;
      default:
        return PostTopic.funnyAndCute;
    }
  }

  String get translationKey {
    switch (this) {
      case PostTopic.funnyAndCute:
        return ViewConstants.funnyAndCute;
      case PostTopic.story:
        return ViewConstants.story;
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
      case PostTopic.random:
        return ViewConstants.random;
      case PostTopic.recommendations:
        return ViewConstants.recommendations;
      case PostTopic.others:
        return ViewConstants.otherTopics;
    }
  }

  String get localizedString {
    return translationKey.tr();
  }

  Color get color {
    switch (this) {
      case PostTopic.funnyAndCute:
        return Colors.teal;
      case PostTopic.story:
        return Colors.brown;
      case PostTopic.healthUpdate:
        return Colors.blue;
      case PostTopic.diet:
        return Colors.green;
      case PostTopic.helpAndSupport:
        return Colors.orange;
      case PostTopic.training:
        return Colors.purple;
      case PostTopic.lostAndFound:
        return Colors.red;
      case PostTopic.adoptionAndRescue:
        return Colors.pink;
      case PostTopic.memorial:
        return Colors.indigo;
      case PostTopic.random:
        return Colors.cyan;
      case PostTopic.recommendations:
        return Colors.amber;
      case PostTopic.others:
        return Colors.grey;
    }
  }
}

enum NotificationType {
  postLike,
  comment,
  commentLike,
  commentReply,
  system;

  static NotificationType fromString(String value) {
    switch (value.toUpperCase()) {
      case 'POST_LIKE':
        return NotificationType.postLike;
      case 'COMMENT':
        return NotificationType.comment;
      case 'COMMENT_LIKE':
        return NotificationType.commentLike;
      case 'COMMENT_REPLY':
        return NotificationType.commentReply;
      case 'SYSTEM':
        return NotificationType.system;
      default:
        return NotificationType.system;
    }
  }

  String get value {
    switch (this) {
      case NotificationType.postLike:
        return 'POST_LIKE';
      case NotificationType.comment:
        return 'COMMENT';
      case NotificationType.commentLike:
        return 'COMMENT_LIKE';
      case NotificationType.commentReply:
        return 'COMMENT_REPLY';
      case NotificationType.system:
        return 'SYSTEM';
    }
  }
}

enum NotificationStatus {
  pending,
  sent,
  cancelled;

  static NotificationStatus fromString(String value) {
    switch (value.toUpperCase()) {
      case 'PENDING':
        return NotificationStatus.pending;
      case 'SENT':
        return NotificationStatus.sent;
      case 'CANCELLED':
        return NotificationStatus.cancelled;
      default:
        return NotificationStatus.pending;
    }
  }

  String get value {
    switch (this) {
      case NotificationStatus.pending:
        return 'PENDING';
      case NotificationStatus.sent:
        return 'SENT';
      case NotificationStatus.cancelled:
        return 'CANCELLED';
    }
  }
}

enum UserTier {
  free,
  premium;

  String get value {
    switch (this) {
      case UserTier.free:
        return 'FREE';
      case UserTier.premium:
        return 'PREMIUM';
    }
  }

  static UserTier fromString(String value) {
    switch (value.toUpperCase()) {
      case 'FREE':
        return UserTier.free;
      case 'PREMIUM':
        return UserTier.premium;
      default:
        return UserTier.free;
    }
  }
}

enum MessageStatus {
  unread,
  read,
  sending;

  String get value {
    switch (this) {
      case MessageStatus.unread:
        return 'UNREAD';
      case MessageStatus.read:
        return 'READ';
      case MessageStatus.sending:
        return 'SENDING';
    }
  }

  static MessageStatus fromString(String value) {
    switch (value.toUpperCase()) {
      case 'UNREAD':
        return MessageStatus.unread;
      case 'READ':
        return MessageStatus.read;
      case 'SENDING':
        return MessageStatus.sending;
      default:
        return MessageStatus.unread;
    }
  }
}

enum AccountStatus {
  active,
  suspended;

  String get value {
    switch (this) {
      case AccountStatus.active:
        return 'ACTIVE';
      case AccountStatus.suspended:
        return 'SUSPENDED';
    }
  }

  static AccountStatus fromString(String value) {
    switch (value.toUpperCase()) {
      case 'ACTIVE':
        return AccountStatus.active;
      case 'SUSPENDED':
        return AccountStatus.suspended;
      default:
        return AccountStatus.active;
    }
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
