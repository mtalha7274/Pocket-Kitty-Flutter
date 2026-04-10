import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  // Firebase
  static const String requiredMinimumVersion = 'requiredMinimumVersion';
  static const String recommendedMinimumVersion = 'recommendedMinimumVersion';
  static const String requiredMinimumVersionAndroid =
      'requiredMinimumVersionAndroid';
  static const String recommendedMinimumVersionAndroid =
      'recommendedMinimumVersionAndroid';
  static const String requiredMinimumVersionDebug =
      'requiredMinimumVersionDebug';
  static const String recommendedMinimumVersionDebug =
      'recommendedMinimumVersionDebug';

  // FontSize
  static const double font2Px = 2.0;
  static const double font4Px = 4.0;
  static const double font6Px = 6.0;
  static const double font8Px = 8.0;
  static const double font10Px = 10.0;
  static const double font12Px = 12.0;
  static const double font14Px = 14.0;
  static const double font16Px = 16.0;
  static const double font18Px = 18.0;
  static const double font20Px = 20.0;
  static const double font22Px = 22.0;
  static const double font24Px = 24.0;
  static const double font32Px = 32.0;
  static const double font72Px = 72.0;

  // Gap
  static const double gap0Px = 0.0;
  static const double gap2Px = 2.0;
  static const double gap4Px = 4.0;
  static const double gap6Px = 6.0;
  static const double gap8Px = 8.0;
  static const double gap10Px = 10.0;
  static const double gap12Px = 12.0;
  static const double gap14Px = 14.0;
  static const double gap16Px = 16.0;
  static const double gap18Px = 18.0;
  static const double gap20Px = 20.0;
  static const double gap22Px = 22.0;
  static const double gap24Px = 24.0;
  static const double gap32Px = 32.0;

  // Local Storage keys
  static const String theme = 'theme';
  static const String language = 'language';
  static const String skippedVersion = 'skippedVersion';
  static const String recentLocationSearches = 'recentLocationSearches';
  static const String recentTopicSelections = 'recent_topic_selections';
  static const String trendingTopicsCache = 'trending_topics_cache';
  static const String trendingTopicsVisitCount = 'trending_topics_visit_count';

  // App Links
  static const String countryUrl = "http://ip-api.com";
  static const String emailScheme = 'mailto';
  static const String appleSignInRedirectUrl =
      'com.thepocketkitty.app://apple-signin-redirect';

  // .env
  static final bool debug = dotenv.env['DEBUG'] == 'true';
  static final String? supabaseUrlProd = dotenv.env['SUPABASE_URL_PROD'];
  static final String? supabasePublishableKeyProd =
      dotenv.env['SUPABASE_PUBLISHABLE_KEY_PROD'];
  static final String? supabaseUrlDev = dotenv.env['SUPABASE_URL_DEV'];
  static final String? supabasePublishableKeyDev =
      dotenv.env['SUPABASE_PUBLISHABLE_KEY_DEV'];

  static final String? cloudflareS3Api = dotenv.env['CLOUDFLARE_S3_API'];
  static final String? cloudflareAccessKeyIdCommunity =
      dotenv.env['CLOUDFLARE_ACCESS_KEY_ID_COMMUNITY'];
  static final String? cloudflareSecretAccessKeyCommunity =
      dotenv.env['CLOUDFLARE_SECRET_ACCESS_KEY_COMMUNITY'];
  static final String? cloudflareAccessKeyIdChats =
      dotenv.env['CLOUDFLARE_ACCESS_KEY_ID_CHATS'];
  static final String? cloudflareSecretAccessKeyChats =
      dotenv.env['CLOUDFLARE_SECRET_ACCESS_KEY_CHATS'];

  static String? get supabaseUrl => debug ? supabaseUrlDev : supabaseUrlProd;
  static String? get supabasePublishableKey =>
      debug ? supabasePublishableKeyDev : supabasePublishableKeyProd;

  // Border Radius
  static const double radius10Px = 10.0;
  static const double radius12Px = 12.0;
  static const double radius16Px = 16.0;
  static const double radius24Px = 24.0;
  static const double radiusMax = 999.0;

  // Supabase Tables
  static const String usersTable = 'users';
  static const String postsTable = 'posts';
  static const String topicsTable = 'topics';

  static const int topicNameMaxLength = 100;
  static const int topicDescriptionMaxLength = 500;
  static const String postCommentsTable = 'post_comments';
  static const String postLikesTable = 'post_likes';
  static const String commentLikesTable = 'comment_likes';
  static const String hiddenPostsTable = 'hidden_posts';
  static const String blockedUsersTable = 'blocked_users';
  static const String postReportsTable = 'post_reports';
  static const String userReportsTable = 'user_reports';
  static const String locationsTable = 'locations';
  static const String countriesTable = 'countries';
  static const String notificationsTable = 'notifications';
  static const String devicesTable = 'devices';
  static const String conversationsTable = 'conversations';
  static const String messagesTable = 'messages';

  // Supabase Views
  static const String postsFeedView = 'posts_feed';
  static const String postCommentsView = 'comments_view';
  static const String notificationsView = 'notifications_view';
  static const String conversationsView = 'conversations_view';
  static const String messagesView = 'messages_view';

  // Supabase RPCs
  static const String getMyConversationsRpc = 'get_my_conversations';
  static const String getOrCreateConversationRpc = 'get_or_create_conversation';
  static const String getMessagesRpc = 'get_messages';
  static const String sendMessageRpc = 'send_message';
  static const String getMessagesSinceRpc = 'get_messages_since';
  static const String getUnreadCountRpc = 'get_unread_count';
  static const String markMessagesReadRpc = 'mark_messages_read';
  // Supabase Storage
  static const String communityStorageBucket = 'community';
  static const String chatStorageBucket = 'chat';

  // Other Constants
  static const String mediaTypeImage = 'image';
  static const String mediaTypeVideo = 'video';
  static const String mediaStorageR2 = 'r2';
  static const int maxPostMediaCount = 4;
  static const int maxVideoDurationMs = 31000;
  static const double videoAutoplayVisibilityThreshold = 0.7;
  static const double singleMediaMinHeightFactor = 0.30;
  static const double singleMediaMaxHeightFactor = 0.70;
}

class ConversationFields {
  static const String id = 'id';
  static const String participant1Id = 'participant_1_id';
  static const String participant2Id = 'participant_2_id';
  static const String lastMessageId = 'last_message_id';
  static const String lastMessageAt = 'last_message_at';
  static const String deletedAtByParticipant1 = 'deleted_at_by_participant_1';
  static const String deletedAtByParticipant2 = 'deleted_at_by_participant_2';
  static const String createdAt = 'created_at';
  static const String participant1Name = 'participant_1_name';
  static const String participant1Avatar = 'participant_1_avatar';
  static const String participant2Name = 'participant_2_name';
  static const String participant2Avatar = 'participant_2_avatar';
  static const String lastMessageContent = 'last_message_content';
  static const String lastMessageMediaUrl = 'last_message_media_url';
  static const String lastMessageSenderId = 'last_message_sender_id';
  static const String lastMessageStatus = 'last_message_status';
}

class MessageFields {
  static const String id = 'id';
  static const String conversationId = 'conversation_id';
  static const String senderId = 'sender_id';
  static const String content = 'content';
  static const String mediaUrl = 'media_url';
  static const String messageStatus = 'message_status';
  static const String deletedAt = 'deleted_at';
  static const String createdAt = 'created_at';
  static const String senderName = 'sender_name';
  static const String senderAvatar = 'sender_avatar';
}
