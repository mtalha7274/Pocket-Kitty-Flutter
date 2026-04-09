import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/resources/data_state.dart';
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
        final conversations = <ConversationModel>[];
        DateTime? currentCursor = cursor;

        while (conversations.length < limit) {
          var query =
              _supabase.from(AppConstants.conversationsView).select().or(
                    '${ConversationFields.participant1Id}.eq.$userId,'
                    '${ConversationFields.participant2Id}.eq.$userId',
                  );

          if (currentCursor != null) {
            query = query.lt(
              ConversationFields.lastMessageAt,
              currentCursor.toIso8601String(),
            );
          }

          final response = await query
              .order(ConversationFields.lastMessageAt, ascending: false)
              .limit(limit);

          final fetchedConversations = (response as List)
              .map((json) =>
                  ConversationModel.fromJson(json as Map<String, dynamic>))
              .toList();

          if (fetchedConversations.isEmpty) {
            break;
          }

          for (final conversation in fetchedConversations) {
            if (_isConversationVisibleToUser(conversation, userId)) {
              conversations.add(conversation);
              if (conversations.length == limit) {
                break;
              }
            }
          }

          if (fetchedConversations.length < limit) {
            break;
          }

          currentCursor = fetchedConversations.last.lastMessageAt;
        }

        return conversations;
      },
    );
  }

  Future<DataState<ConversationModel>> getOrCreateConversation({
    required int currentUserId,
    required int otherUserId,
  }) async {
    return await ErrorHandler.onNetworkRequest<ConversationModel>(
      fetch: () async {
        final rpcResponse = await _supabase.rpc(
          AppConstants.getOrCreateConversationRpc,
          params: {
            'p_other_user_id': otherUserId,
          },
        );

        final conversationId = _parseConversationId(rpcResponse);
        final conversationFromView = await _supabase
            .from(AppConstants.conversationsView)
            .select()
            .eq(ConversationFields.id, conversationId)
            .single();

        return ConversationModel.fromJson(conversationFromView);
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
        if (senderId <= 0) {
          throw StateError('Invalid sender id.');
        }

        final normalizedContent = _normalizeNullableText(content);
        final normalizedMedia = _normalizeMedia(media);
        final rpcResponse = await _supabase.rpc(
          AppConstants.sendMessageRpc,
          params: {
            'p_conversation_id': conversationId,
            'p_content': normalizedContent,
            'p_media_url': normalizedMedia?.toDatabaseValue(),
          },
        );

        final messageId = _parseMessageId(rpcResponse);
        final insertedMessage = await _supabase
            .from(AppConstants.messagesTable)
            .select(MessageFields.createdAt)
            .eq(MessageFields.id, messageId)
            .single();

        final createdAt = insertedMessage[MessageFields.createdAt] as String;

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
  }) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase.rpc(
          AppConstants.markMessagesReadRpc,
          params: {
            'p_conversation_id': conversationId,
          },
        );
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
              deletedField: DateTime.now().toUtc().toIso8601String(),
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

  int _parseConversationId(dynamic response) {
    if (response is int) return response;
    if (response is num) return response.toInt();
    if (response is String) {
      final parsedId = int.tryParse(response);
      if (parsedId != null) {
        return parsedId;
      }
    }

    if (response is Map<String, dynamic>) {
      final parsedId = _parseConversationId(response[ConversationFields.id]);
      if (parsedId > 0) {
        return parsedId;
      }
    }

    if (response is List && response.isNotEmpty) {
      final parsedId = _parseConversationId(response.first);
      if (parsedId > 0) {
        return parsedId;
      }
    }

    throw StateError('Unable to parse conversation id from RPC response.');
  }

  int _parseMessageId(dynamic response) {
    if (response is int) return response;
    if (response is num) return response.toInt();
    if (response is String) {
      final parsedId = int.tryParse(response);
      if (parsedId != null) {
        return parsedId;
      }
    }

    if (response is Map<String, dynamic> && response.isNotEmpty) {
      for (final value in response.values) {
        final parsedId = _tryParsePositiveInt(value);
        if (parsedId != null) {
          return parsedId;
        }
      }
    }

    if (response is List && response.isNotEmpty) {
      final parsedId = _parseMessageId(response.first);
      if (parsedId > 0) {
        return parsedId;
      }
    }

    throw StateError('Unable to parse message id from RPC response.');
  }

  int? _tryParsePositiveInt(dynamic value) {
    if (value is int && value > 0) return value;
    if (value is num && value > 0) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null && parsed > 0) {
        return parsed;
      }
    }
    return null;
  }

  bool _isConversationVisibleToUser(
    ConversationModel conversation,
    int userId,
  ) {
    DateTime? deletedAt;

    if (conversation.participant1Id == userId) {
      deletedAt = conversation.deletedAtByParticipant1;
    } else if (conversation.participant2Id == userId) {
      deletedAt = conversation.deletedAtByParticipant2;
    } else {
      return false;
    }

    if (deletedAt == null) {
      return true;
    }

    return conversation.lastMessageAt.isAfter(deletedAt);
  }
}
