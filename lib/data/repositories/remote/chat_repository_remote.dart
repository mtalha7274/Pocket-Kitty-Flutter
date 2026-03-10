import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/resources/data_state.dart';
import '../../../core/utils/enums.dart';
import '../../../core/resources/error_handler.dart';
import '../../../models/conversation_model.dart';
import '../../../models/message_model.dart';

class ChatRepositoryRemote {
  final SupabaseClient _supabase;

  ChatRepositoryRemote(this._supabase);

  Future<DataState<List<ConversationModel>>> getConversations({
    required int userId,
    required int limit,
    DateTime? cursor,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<ConversationModel>>(
      fetch: () async {
        var query = _supabase.from(AppConstants.conversationsView).select().or(
              'and(${ConversationFields.participant1Id}.eq.$userId,'
              '${ConversationFields.deletedAtByParticipant1}.is.null),'
              'and(${ConversationFields.participant2Id}.eq.$userId,'
              '${ConversationFields.deletedAtByParticipant2}.is.null)',
            );

        if (cursor != null) {
          query = query.lt(
            ConversationFields.lastMessageAt,
            cursor.toIso8601String(),
          );
        }

        final response = await query
            .order(ConversationFields.lastMessageAt, ascending: false)
            .limit(limit);

        return (response as List)
            .map((json) =>
                ConversationModel.fromJson(json as Map<String, dynamic>))
            .toList();
      },
    );
  }

  Future<DataState<ConversationModel>> getOrCreateConversation({
    required int currentUserId,
    required int otherUserId,
  }) async {
    return await ErrorHandler.onNetworkRequest<ConversationModel>(
      fetch: () async {
        final existingConversation = await _supabase
            .from(AppConstants.conversationsTable)
            .select()
            .or(
              'and(${ConversationFields.participant1Id}.eq.$currentUserId,'
              '${ConversationFields.participant2Id}.eq.$otherUserId),'
              'and(${ConversationFields.participant1Id}.eq.$otherUserId,'
              '${ConversationFields.participant2Id}.eq.$currentUserId)',
            )
            .order(ConversationFields.createdAt, ascending: false)
            .limit(1)
            .maybeSingle();

        Map<String, dynamic> conversationJson;

        if (existingConversation != null) {
          conversationJson = existingConversation;

          final isParticipant1 =
              conversationJson[ConversationFields.participant1Id] ==
                  currentUserId;
          final deletedField = isParticipant1
              ? ConversationFields.deletedAtByParticipant1
              : ConversationFields.deletedAtByParticipant2;

          if (conversationJson[deletedField] != null) {
            await _supabase.from(AppConstants.conversationsTable).update({
              deletedField: null,
            }).eq(
              ConversationFields.id,
              conversationJson[ConversationFields.id] as int,
            );
          }
        } else {
          conversationJson = await _supabase
              .from(AppConstants.conversationsTable)
              .insert({
                ConversationFields.participant1Id: currentUserId,
                ConversationFields.participant2Id: otherUserId,
              })
              .select()
              .single();
        }

        final conversationId = conversationJson[ConversationFields.id] as int;
        final conversationFromView = await _supabase
            .from(AppConstants.conversationsView)
            .select()
            .eq(ConversationFields.id, conversationId)
            .maybeSingle();

        if (conversationFromView != null) {
          return ConversationModel.fromJson(conversationFromView);
        }

        return ConversationModel.fromJson(conversationJson);
      },
    );
  }

  Future<DataState<List<MessageModel>>> getMessages({
    required int conversationId,
    required int limit,
    int? cursor,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<MessageModel>>(
      fetch: () async {
        var query = _supabase
            .from(AppConstants.messagesView)
            .select()
            .eq(MessageFields.conversationId, conversationId);

        if (cursor != null) {
          query = query.lt(MessageFields.id, cursor);
        }

        final response =
            await query.order(MessageFields.id, ascending: false).limit(limit);

        return (response as List)
            .map((json) => MessageModel.fromJson(json as Map<String, dynamic>))
            .toList();
      },
    );
  }

  Future<DataState<List<MessageModel>>> getMessagesSince({
    required int conversationId,
    required int sinceMessageId,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<MessageModel>>(
      fetch: () async {
        final response = await _supabase.rpc(
          AppConstants.getMessagesSinceRpc,
          params: {
            'p_conversation_id': conversationId,
            'p_since_id': sinceMessageId,
          },
        );

        final rows = response as List? ?? const [];
        return rows
            .map((json) => MessageModel.fromJson(json as Map<String, dynamic>))
            .toList();
      },
    );
  }

  Future<DataState<int>> getUnreadCount({
    required int currentUserId,
  }) async {
    return await ErrorHandler.onNetworkRequest<int>(
      fetch: () async {
        final response = await _supabase.rpc(
          AppConstants.getUnreadCountRpc,
          params: {
            'p_user_id': currentUserId,
          },
        );

        return _parseUnreadCount(response);
      },
    );
  }

  Future<DataState<MessageModel>> sendMessage({
    required int conversationId,
    required int senderId,
    String? content,
    MessageMedia? media,
  }) async {
    return await ErrorHandler.onNetworkRequest<MessageModel>(
      fetch: () async {
        final normalizedContent = _normalizeNullableText(content);
        final normalizedMedia = _normalizeMedia(media);
        final insertedMessage = await _supabase
            .from(AppConstants.messagesTable)
            .insert({
              MessageFields.conversationId: conversationId,
              MessageFields.senderId: senderId,
              MessageFields.content: normalizedContent,
              MessageFields.mediaUrl: normalizedMedia?.toJson(),
            })
            .select()
            .single();

        final createdAt = insertedMessage[MessageFields.createdAt] as String;
        final messageId = insertedMessage[MessageFields.id] as int;

        await _supabase.from(AppConstants.conversationsTable).update({
          ConversationFields.lastMessageId: messageId,
          ConversationFields.lastMessageAt: createdAt,
        }).eq(ConversationFields.id, conversationId);

        final response = await _supabase
            .from(AppConstants.messagesView)
            .select()
            .eq(MessageFields.id, messageId)
            .single();

        return MessageModel.fromJson(response);
      },
    );
  }

  Future<DataState<void>> markMessagesAsRead({
    required int conversationId,
    required int currentUserId,
  }) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase
            .from(AppConstants.messagesTable)
            .update({
              MessageFields.messageStatus: MessageStatus.read.value,
            })
            .eq(MessageFields.conversationId, conversationId)
            .neq(MessageFields.senderId, currentUserId)
            .eq(MessageFields.messageStatus, MessageStatus.unread.value)
            .filter(MessageFields.deletedAt, 'is', null);
      },
    );
  }

  Future<DataState<void>> deleteConversation({
    required int conversationId,
    required int currentUserId,
    required bool isParticipant1,
  }) async {
    final deletedField = isParticipant1
        ? ConversationFields.deletedAtByParticipant1
        : ConversationFields.deletedAtByParticipant2;
    final participantField = isParticipant1
        ? ConversationFields.participant1Id
        : ConversationFields.participant2Id;

    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase
            .from(AppConstants.conversationsTable)
            .update({
              deletedField: DateTime.now().toIso8601String(),
            })
            .eq(ConversationFields.id, conversationId)
            .eq(participantField, currentUserId);
      },
    );
  }

  String? _normalizeNullableText(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  MessageMedia? _normalizeMedia(MessageMedia? media) {
    if (media == null) {
      return null;
    }

    final normalizedUrl = _normalizeNullableText(media.url);
    if (normalizedUrl == null) {
      return null;
    }

    return media.copyWith(url: normalizedUrl);
  }

  int _parseUnreadCount(dynamic response) {
    if (response == null) return 0;
    if (response is int) return response;
    if (response is num) return response.toInt();
    if (response is String) return int.tryParse(response) ?? 0;

    if (response is Map<String, dynamic> && response.isNotEmpty) {
      return _parseUnreadCount(response.values.first);
    }

    if (response is List && response.isNotEmpty) {
      return _parseUnreadCount(response.first);
    }

    return 0;
  }
}
