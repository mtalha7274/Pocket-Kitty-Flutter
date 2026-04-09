import '../core/utils/enums.dart';

class NotificationData {
  final int? id;
  final int? recipientId;
  final int? actorId;
  final NotificationType type;
  final String title;
  final String body;
  final Map<String, dynamic>? metadata;
  final bool isRead;
  final DateTime? createdAt;
  final String? actorName;
  final String? actorPhotoUrl;

  NotificationData({
    this.id,
    this.recipientId,
    this.actorId,
    this.actorName,
    this.actorPhotoUrl,
    required this.type,
    required this.title,
    required this.body,
    this.metadata,
    this.isRead = false,
    this.createdAt,
  });

  factory NotificationData.fromJson(Map<String, dynamic> json) {
    return NotificationData(
      id: json['id'] as int?,
      recipientId: json['recipient_id'] as int?,
      actorId: json['actor_id'] as int?,
      actorName: json['actor_name'] as String?,
      actorPhotoUrl: json['actor_avatar'] as String?,
      type: NotificationType.fromString(json['type'] as String? ?? 'SYSTEM'),
      isRead: json['is_read'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
      title: json['title'] as String,
      body: json['body'] as String,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (recipientId != null) 'recipient_id': recipientId,
      if (actorId != null) 'actor_id': actorId,
      'type': type.value,
      'title': title,
      'body': body,
      if (metadata != null) 'metadata': metadata,
    };
  }

  NotificationData copyWith({
    int? id,
    int? recipientId,
    int? actorId,
    String? actorName,
    String? actorPhotoUrl,
    NotificationType? type,
    String? title,
    String? body,
    Map<String, dynamic>? metadata,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return NotificationData(
      id: id ?? this.id,
      recipientId: recipientId ?? this.recipientId,
      actorId: actorId ?? this.actorId,
      actorName: actorName ?? this.actorName,
      actorPhotoUrl: actorPhotoUrl ?? this.actorPhotoUrl,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      metadata: metadata ?? this.metadata,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

enum DevicePlatform {
  ios,
  android,
  web;

  String get value {
    switch (this) {
      case DevicePlatform.ios:
        return 'IOS';
      case DevicePlatform.android:
        return 'ANDROID';
      case DevicePlatform.web:
        return 'WEB';
    }
  }

  static DevicePlatform fromString(String value) {
    switch (value.toUpperCase()) {
      case 'IOS':
        return DevicePlatform.ios;
      case 'ANDROID':
        return DevicePlatform.android;
      case 'WEB':
        return DevicePlatform.web;
      default:
        return DevicePlatform.android;
    }
  }
}

class AppUserDevice {
  final int? id;
  final DateTime createdAt;
  final int userId;
  final String token;
  final DevicePlatform platform;
  final DateTime? lastActiveAt;

  AppUserDevice({
    this.id,
    required this.createdAt,
    required this.userId,
    required this.token,
    required this.platform,
    this.lastActiveAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'token': token,
      'platform': platform.value,
      if (lastActiveAt != null)
        'last_active_at': lastActiveAt!.toUtc().toIso8601String(),
    };
  }

  factory AppUserDevice.fromJson(Map<String, dynamic> json) {
    return AppUserDevice(
      id: json['id'] as int?,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      userId: json['user_id'] as int,
      token: json['token'] as String,
      platform: DevicePlatform.fromString(json['platform'] as String),
      lastActiveAt: json['last_active_at'] != null
          ? DateTime.parse(json['last_active_at'] as String).toLocal()
          : null,
    );
  }

  AppUserDevice copyWith({
    int? id,
    DateTime? createdAt,
    int? userId,
    String? token,
    DevicePlatform? platform,
    DateTime? lastActiveAt,
  }) {
    return AppUserDevice(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      userId: userId ?? this.userId,
      token: token ?? this.token,
      platform: platform ?? this.platform,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
    );
  }
}
