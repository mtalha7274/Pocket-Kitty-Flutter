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

  int get value {
    switch (this) {
      case PostTopic.funnyAndCute:
        return 1;
      case PostTopic.healthUpdate:
        return 2;
      case PostTopic.diet:
        return 3;
      case PostTopic.helpAndSupport:
        return 4;
      case PostTopic.training:
        return 5;
      case PostTopic.lostAndFound:
        return 6;
      case PostTopic.adoptionAndRescue:
        return 7;
      case PostTopic.memorial:
        return 8;
      case PostTopic.random:
        return 9;
      case PostTopic.recommendations:
        return 10;
      case PostTopic.others:
        return 11;
    }
  }

  static PostTopic fromValue(int value) {
    switch (value) {
      case 1:
        return PostTopic.funnyAndCute;
      case 2:
        return PostTopic.healthUpdate;
      case 3:
        return PostTopic.diet;
      case 4:
        return PostTopic.helpAndSupport;
      case 5:
        return PostTopic.training;
      case 6:
        return PostTopic.lostAndFound;
      case 7:
        return PostTopic.adoptionAndRescue;
      case 8:
        return PostTopic.memorial;
      case 9:
        return PostTopic.random;
      case 10:
        return PostTopic.recommendations;
      case 11:
        return PostTopic.others;
      default:
        return PostTopic.funnyAndCute;
    }
  }

  String get translationKey {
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

enum AccountStatus {
  active,
  suspended,
  deleted;

  String get value {
    switch (this) {
      case AccountStatus.active:
        return 'ACTIVE';
      case AccountStatus.suspended:
        return 'SUSPENDED';
      case AccountStatus.deleted:
        return 'DELETED';
    }
  }

  static AccountStatus fromString(String value) {
    switch (value.toUpperCase()) {
      case 'ACTIVE':
        return AccountStatus.active;
      case 'SUSPENDED':
        return AccountStatus.suspended;
      case 'DELETED':
        return AccountStatus.deleted;
      default:
        return AccountStatus.active;
    }
  }
}
