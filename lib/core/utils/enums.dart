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
  premium,
  elite;

  String get value {
    switch (this) {
      case UserTier.free:
        return 'FREE';
      case UserTier.premium:
        return 'PREMIUM';
      case UserTier.elite:
        return 'ELITE';
    }
  }

  static UserTier fromString(String value) {
    switch (value.toUpperCase()) {
      case 'FREE':
        return UserTier.free;
      case 'PREMIUM':
        return UserTier.premium;
      case 'ELITE':
        return UserTier.elite;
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

enum ReportReason {
  spam,
  harassment,
  hate,
  nudity,
  violence,
  misinformation,
  scam,
  animalAbuse,
  other;

  String get value {
    switch (this) {
      case ReportReason.spam:
        return 'SPAM';
      case ReportReason.harassment:
        return 'HARASSMENT';
      case ReportReason.hate:
        return 'HATE';
      case ReportReason.nudity:
        return 'NUDITY';
      case ReportReason.violence:
        return 'VIOLENCE';
      case ReportReason.misinformation:
        return 'MISINFORMATION';
      case ReportReason.scam:
        return 'SCAM';
      case ReportReason.animalAbuse:
        return 'ANIMAL_ABUSE';
      case ReportReason.other:
        return 'OTHER';
    }
  }

  String get labelKey {
    switch (this) {
      case ReportReason.spam:
        return 'reportReasonSpam';
      case ReportReason.harassment:
        return 'reportReasonHarassment';
      case ReportReason.hate:
        return 'reportReasonHate';
      case ReportReason.nudity:
        return 'reportReasonNudity';
      case ReportReason.violence:
        return 'reportReasonViolence';
      case ReportReason.misinformation:
        return 'reportReasonMisinformation';
      case ReportReason.scam:
        return 'reportReasonScam';
      case ReportReason.animalAbuse:
        return 'reportReasonAnimalAbuse';
      case ReportReason.other:
        return 'reportReasonOther';
    }
  }

  bool get requiresDescription => this == ReportReason.other;

  static ReportReason fromString(String value) {
    switch (value.toUpperCase()) {
      case 'SPAM':
        return ReportReason.spam;
      case 'HARASSMENT':
        return ReportReason.harassment;
      case 'HATE':
        return ReportReason.hate;
      case 'NUDITY':
        return ReportReason.nudity;
      case 'VIOLENCE':
        return ReportReason.violence;
      case 'MISINFORMATION':
        return ReportReason.misinformation;
      case 'SCAM':
        return ReportReason.scam;
      case 'ANIMAL_ABUSE':
        return ReportReason.animalAbuse;
      case 'OTHER':
      default:
        return ReportReason.other;
    }
  }
}
