import '../core/constants/app_constants.dart';

class MessageModel {
  final int id;
  final int conversationId;
  final int senderId;
  final String? content;
  final String? mediaUrl;
  final String messageStatus;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final String? senderName;
  final String? senderAvatar;
  final String? uiId;

  MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    this.content,
    this.mediaUrl,
    required this.messageStatus,
    this.deletedAt,
    required this.createdAt,
    this.senderName,
    this.senderAvatar,
    this.uiId,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json[MessageFields.id] as int,
      conversationId: json[MessageFields.conversationId] as int,
      senderId: json[MessageFields.senderId] as int,
      content: json[MessageFields.content] as String?,
      mediaUrl: json[MessageFields.mediaUrl] as String?,
      messageStatus: json[MessageFields.messageStatus] as String,
      deletedAt: json[MessageFields.deletedAt] != null
          ? DateTime.parse(json[MessageFields.deletedAt] as String).toLocal()
          : null,
      createdAt:
          DateTime.parse(json[MessageFields.createdAt] as String).toLocal(),
      senderName: json[MessageFields.senderName] as String?,
      senderAvatar: json[MessageFields.senderAvatar] as String?,
      uiId: null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      MessageFields.conversationId: conversationId,
      MessageFields.senderId: senderId,
      if (content != null) MessageFields.content: content,
      if (mediaUrl != null) MessageFields.mediaUrl: mediaUrl,
      MessageFields.messageStatus: messageStatus,
      if (deletedAt != null)
        MessageFields.deletedAt: deletedAt!.toUtc().toIso8601String(),
    };
  }

  MessageModel copyWith({
    int? id,
    int? conversationId,
    int? senderId,
    String? content,
    String? mediaUrl,
    String? messageStatus,
    DateTime? deletedAt,
    DateTime? createdAt,
    String? senderName,
    String? senderAvatar,
    String? uiId,
  }) {
    return MessageModel(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      content: content ?? this.content,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      messageStatus: messageStatus ?? this.messageStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      createdAt: createdAt ?? this.createdAt,
      senderName: senderName ?? this.senderName,
      senderAvatar: senderAvatar ?? this.senderAvatar,
      uiId: uiId ?? this.uiId,
    );
  }

  bool isSentByMe(int currentUserId) => senderId == currentUserId;

  bool get isRead => messageStatus == AppConstants.readMessageStatus;

  bool get isDeleted => deletedAt != null;

  bool get isMediaOnly => content == null && mediaUrl != null;

  bool get isTextOnly => content != null && mediaUrl == null;
}
