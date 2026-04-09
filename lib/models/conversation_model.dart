import '../core/constants/app_constants.dart';
import '../core/utils/enums.dart';
import 'message_model.dart';

class ConversationModel {
  final int id;
  final int participant1Id;
  final int participant2Id;
  final int? lastMessageId;
  final DateTime lastMessageAt;
  final DateTime? deletedAtByParticipant1;
  final DateTime? deletedAtByParticipant2;
  final DateTime createdAt;
  final String? participant1Name;
  final String? participant1Avatar;
  final String? participant2Name;
  final String? participant2Avatar;
  final String? lastMessageContent;
  final String? lastMessageMediaUrl;
  final int? lastMessageSenderId;
  final String? lastMessageStatus;

  ConversationModel({
    required this.id,
    required this.participant1Id,
    required this.participant2Id,
    this.lastMessageId,
    required this.lastMessageAt,
    this.deletedAtByParticipant1,
    this.deletedAtByParticipant2,
    required this.createdAt,
    this.participant1Name,
    this.participant1Avatar,
    this.participant2Name,
    this.participant2Avatar,
    this.lastMessageContent,
    this.lastMessageMediaUrl,
    this.lastMessageSenderId,
    this.lastMessageStatus,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    final parsedCreatedAt = _parseDateTime(json[ConversationFields.createdAt]);
    final parsedLastMessageAt =
        _parseDateTime(json[ConversationFields.lastMessageAt]) ??
            parsedCreatedAt ??
            DateTime.now();

    return ConversationModel(
      id: json[ConversationFields.id] as int,
      participant1Id: json[ConversationFields.participant1Id] as int,
      participant2Id: json[ConversationFields.participant2Id] as int,
      lastMessageId: json[ConversationFields.lastMessageId] as int?,
      lastMessageAt: parsedLastMessageAt,
      deletedAtByParticipant1:
          _parseDateTime(json[ConversationFields.deletedAtByParticipant1]),
      deletedAtByParticipant2:
          _parseDateTime(json[ConversationFields.deletedAtByParticipant2]),
      createdAt: parsedCreatedAt ?? parsedLastMessageAt,
      participant1Name: json[ConversationFields.participant1Name] as String?,
      participant1Avatar:
          json[ConversationFields.participant1Avatar] as String?,
      participant2Name: json[ConversationFields.participant2Name] as String?,
      participant2Avatar:
          json[ConversationFields.participant2Avatar] as String?,
      lastMessageContent:
          json[ConversationFields.lastMessageContent] as String?,
      lastMessageMediaUrl: MessageMedia.fromDatabaseValue(
        json[ConversationFields.lastMessageMediaUrl],
      )?.url,
      lastMessageSenderId: json[ConversationFields.lastMessageSenderId] as int?,
      lastMessageStatus: json[ConversationFields.lastMessageStatus] as String?,
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toLocal();
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.parse(value).toLocal();
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      ConversationFields.participant1Id: participant1Id,
      ConversationFields.participant2Id: participant2Id,
      if (lastMessageId != null)
        ConversationFields.lastMessageId: lastMessageId,
      ConversationFields.lastMessageAt: lastMessageAt.toUtc().toIso8601String(),
      if (deletedAtByParticipant1 != null)
        ConversationFields.deletedAtByParticipant1:
            deletedAtByParticipant1!.toUtc().toIso8601String(),
      if (deletedAtByParticipant2 != null)
        ConversationFields.deletedAtByParticipant2:
            deletedAtByParticipant2!.toUtc().toIso8601String(),
    };
  }

  ConversationModel copyWith({
    int? id,
    int? participant1Id,
    int? participant2Id,
    int? lastMessageId,
    DateTime? lastMessageAt,
    DateTime? deletedAtByParticipant1,
    DateTime? deletedAtByParticipant2,
    DateTime? createdAt,
    String? participant1Name,
    String? participant1Avatar,
    String? participant2Name,
    String? participant2Avatar,
    String? lastMessageContent,
    String? lastMessageMediaUrl,
    int? lastMessageSenderId,
    String? lastMessageStatus,
  }) {
    return ConversationModel(
      id: id ?? this.id,
      participant1Id: participant1Id ?? this.participant1Id,
      participant2Id: participant2Id ?? this.participant2Id,
      lastMessageId: lastMessageId ?? this.lastMessageId,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      deletedAtByParticipant1:
          deletedAtByParticipant1 ?? this.deletedAtByParticipant1,
      deletedAtByParticipant2:
          deletedAtByParticipant2 ?? this.deletedAtByParticipant2,
      createdAt: createdAt ?? this.createdAt,
      participant1Name: participant1Name ?? this.participant1Name,
      participant1Avatar: participant1Avatar ?? this.participant1Avatar,
      participant2Name: participant2Name ?? this.participant2Name,
      participant2Avatar: participant2Avatar ?? this.participant2Avatar,
      lastMessageContent: lastMessageContent ?? this.lastMessageContent,
      lastMessageMediaUrl: lastMessageMediaUrl ?? this.lastMessageMediaUrl,
      lastMessageSenderId: lastMessageSenderId ?? this.lastMessageSenderId,
      lastMessageStatus: lastMessageStatus ?? this.lastMessageStatus,
    );
  }

  int otherParticipantId(int currentUserId) {
    return currentUserId == participant1Id ? participant2Id : participant1Id;
  }

  String? otherParticipantName(int currentUserId) {
    return currentUserId == participant1Id
        ? participant2Name
        : participant1Name;
  }

  String? otherParticipantAvatar(int currentUserId) {
    return currentUserId == participant1Id
        ? participant2Avatar
        : participant1Avatar;
  }

  bool isDeletedByMe(int currentUserId) {
    if (currentUserId == participant1Id) {
      return deletedAtByParticipant1 != null;
    }
    if (currentUserId == participant2Id) {
      return deletedAtByParticipant2 != null;
    }
    return false;
  }

  bool hasUnreadMessage(int currentUserId) {
    return lastMessageSenderId != null &&
        lastMessageSenderId != currentUserId &&
        lastMessageStatus == MessageStatus.unread.value;
  }
}
