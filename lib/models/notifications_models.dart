import '../core/utils/enums.dart';

class NotificationData {
  final int id;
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
    required this.id,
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
      id: json['id'] as int,
      recipientId: json['recipient_id'] as int?,
      actorId: json['actor_id'] as int?,
      actorName: json['actor_name'] as String?,
      actorPhotoUrl: json['actor_photo_url'] as String?,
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
