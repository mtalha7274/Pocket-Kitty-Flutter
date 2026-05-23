import 'dart:convert' as convert;

import '../core/constants/app_constants.dart';
import '../core/utils/enums.dart';
import 'storage_aware_media.dart';

class MessageMedia implements StorageAwareMedia {
  @override
  final String url;
  final int? height;
  final int? width;
  final String type;
  @override
  final String? storage;
  final String? localPreviewPath;

  MessageMedia({
    required this.url,
    this.height,
    this.width,
    this.type = AppConstants.mediaTypeImage,
    this.storage,
    this.localPreviewPath,
  });

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      if (height != null) 'height': height,
      if (width != null) 'width': width,
      'type': type,
      if (storage != null) 'storage': storage,
    };
  }

  List<Map<String, dynamic>> toDatabaseValue() => [toJson()];

  factory MessageMedia.fromJson(dynamic json) {
    if (json is String) {
      return MessageMedia(url: json);
    }

    final map = json is Map<String, dynamic>
        ? json
        : Map<String, dynamic>.from(json as Map);

    return MessageMedia(
      url: map['url'] as String,
      height: _parseNullableInt(map['height']),
      width: _parseNullableInt(map['width']),
      type: (map['type'] as String?) ?? AppConstants.mediaTypeImage,
      storage: map['storage'] as String?,
    );
  }

  static MessageMedia? fromDatabaseValue(dynamic value) {
    if (value == null) return null;

    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) {
        return null;
      }

      if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
        try {
          final decoded = convert.jsonDecode(trimmed);
          return MessageMedia.fromDatabaseValue(decoded);
        } catch (_) {}
      }

      return MessageMedia(url: trimmed);
    }

    if (value is List) {
      if (value.isEmpty) {
        return null;
      }
      return MessageMedia.fromJson(value.first);
    }

    if (value is Map<String, dynamic> || value is Map<Object?, Object?>) {
      return MessageMedia.fromJson(value);
    }

    return null;
  }

  MessageMedia copyWith({
    String? url,
    int? height,
    int? width,
    String? type,
    String? storage,
    String? localPreviewPath,
  }) {
    return MessageMedia(
      url: url ?? this.url,
      height: height ?? this.height,
      width: width ?? this.width,
      type: type ?? this.type,
      storage: storage ?? this.storage,
      localPreviewPath: localPreviewPath ?? this.localPreviewPath,
    );
  }

  static int? _parseNullableInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }
}

class MessageModel {
  final int id;
  final int conversationId;
  final int senderId;
  final String? content;
  final MessageMedia? media;
  final String messageStatus;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final String? senderName;
  final String? senderAvatar;
  final String? uiId;
  final bool sendFailed;

  MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    this.content,
    this.media,
    required this.messageStatus,
    this.deletedAt,
    required this.createdAt,
    this.senderName,
    this.senderAvatar,
    this.uiId,
    this.sendFailed = false,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json[MessageFields.id] as int,
      conversationId: json[MessageFields.conversationId] as int,
      senderId: json[MessageFields.senderId] as int,
      content: json[MessageFields.content] as String?,
      media: MessageMedia.fromDatabaseValue(json[MessageFields.mediaUrl]),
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
      if (media != null) MessageFields.mediaUrl: media!.toDatabaseValue(),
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
    MessageMedia? media,
    String? messageStatus,
    DateTime? deletedAt,
    DateTime? createdAt,
    String? senderName,
    String? senderAvatar,
    String? uiId,
    bool? sendFailed,
  }) {
    return MessageModel(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      content: content ?? this.content,
      media: media ?? this.media,
      messageStatus: messageStatus ?? this.messageStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      createdAt: createdAt ?? this.createdAt,
      senderName: senderName ?? this.senderName,
      senderAvatar: senderAvatar ?? this.senderAvatar,
      uiId: uiId ?? this.uiId,
      sendFailed: sendFailed ?? this.sendFailed,
    );
  }

  bool isSentByMe(int currentUserId) => senderId == currentUserId;

  bool get isRead => messageStatus == MessageStatus.read.value;

  String? get mediaUrl => media?.url;

  int? get mediaHeight => media?.height;

  int? get mediaWidth => media?.width;
  String? get mediaLocalPreviewPath => media?.localPreviewPath;

  bool get isMediaOnly => content == null && media != null;

  bool get isTextOnly => content != null && media == null;
}
