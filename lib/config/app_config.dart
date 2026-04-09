import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../core/constants/app_constants.dart';

class AppConfig {
  static bool get debug => dotenv.env['DEBUG'] == 'true';

  static const String _communityBucketProd = 'community';
  static const String _communityBucketDev = 'community-dev';
  static const String _chatsBucketProd = 'chats';
  static const String _chatsBucketDev = 'chats-dev';

  static String? get cloudflareS3Api => _env('CLOUDFLARE_S3_API');
  static String? get cloudflareAccessKeyIdCommunity =>
      _env('CLOUDFLARE_ACCESS_KEY_ID_COMMUNITY');
  static String? get cloudflareSecretAccessKeyCommunity =>
      _env('CLOUDFLARE_SECRET_ACCESS_KEY_COMMUNITY');
  static String? get cloudflareAccessKeyIdChats =>
      _env('CLOUDFLARE_ACCESS_KEY_ID_CHATS');
  static String? get cloudflareSecretAccessKeyChats =>
      _env('CLOUDFLARE_SECRET_ACCESS_KEY_CHATS');

  static String? get cloudflarePublicUrlCommunity =>
      _env('CLOUDFLARE_PUBLIC_URL_COMMUNITY');
  static String? get cloudflarePublicUrlCommunityDev =>
      _env('CLOUDFLARE_PUBLIC_URL_COMMUNITY_DEV');
  static String? get cloudflarePublicUrlChats =>
      _env('CLOUDFLARE_PUBLIC_URL_CHATS');
  static String? get cloudflarePublicUrlChatsDev =>
      _env('CLOUDFLARE_PUBLIC_URL_CHATS_DEV');

  static String? resolveCloudflarePublicUrl(
    String logicalBucket, {
    bool? debugOverride,
  }) {
    final isDebug = debugOverride ?? debug;
    switch (logicalBucket) {
      case AppConstants.communityStorageBucket:
        return isDebug
            ? cloudflarePublicUrlCommunityDev
            : cloudflarePublicUrlCommunity;
      case AppConstants.chatStorageBucket:
        return isDebug ? cloudflarePublicUrlChatsDev : cloudflarePublicUrlChats;
      default:
        throw ArgumentError.value(
          logicalBucket,
          'logicalBucket',
          'Unsupported storage bucket.',
        );
    }
  }

// Themes
  static const String light = 'light';
  static const String dark = 'dark';
  static const String defaultTheme = light;

  // Config
  static const String fontFamily = 'Inter';

  // TODO: Add your own bundle id and apple id
  // Example: bundleId = 'com.example.app';
  // Example: appleId = '1234567890';
  static const String bundleId = 'com.thepocketkitty.app';
  static const String appleId = '6760416862';
  static const String appPlaystoreUrl =
      'https://play.google.com/store/apps/details?id=$bundleId';
  static const String appAppstoreUrl = 'https://apps.apple.com/app/id$appleId';
  // TODO: Add your own privacy policy url and terms of use url and contact us email
  static const String privacyPolicyUrl = 'https://thepocketkitty.com/#privacy';
  static const String termsOfUseUrl = 'https://thepocketkitty.com/#terms';
  static const String contactUsEmail = 'support@pocketmicros.com';
  // TODO: Update this flag after firebase setup
  // TODO: Use flutterfire cli for firebase setup and override current implementations
  static const String logPrefix = '[DEV LOG]';

  static String resolveStorageBucketName(
    String logicalBucket, {
    bool? debugOverride,
  }) {
    final isDebug = debugOverride ?? debug;
    switch (logicalBucket) {
      case AppConstants.communityStorageBucket:
        return isDebug ? _communityBucketDev : _communityBucketProd;
      case AppConstants.chatStorageBucket:
        return isDebug ? _chatsBucketDev : _chatsBucketProd;
      default:
        throw ArgumentError.value(
          logicalBucket,
          'logicalBucket',
          'Unsupported storage bucket.',
        );
    }
  }

  static String? resolveCloudflareAccessKeyId(String logicalBucket) {
    switch (logicalBucket) {
      case AppConstants.communityStorageBucket:
        return cloudflareAccessKeyIdCommunity;
      case AppConstants.chatStorageBucket:
        return cloudflareAccessKeyIdChats;
      default:
        throw ArgumentError.value(
          logicalBucket,
          'logicalBucket',
          'Unsupported storage bucket.',
        );
    }
  }

  static String? resolveCloudflareSecretAccessKey(String logicalBucket) {
    switch (logicalBucket) {
      case AppConstants.communityStorageBucket:
        return cloudflareSecretAccessKeyCommunity;
      case AppConstants.chatStorageBucket:
        return cloudflareSecretAccessKeyChats;
      default:
        throw ArgumentError.value(
          logicalBucket,
          'logicalBucket',
          'Unsupported storage bucket.',
        );
    }
  }

  static String? _env(String key) {
    final value = dotenv.env[key]?.trim();
    return value == null || value.isEmpty ? null : value;
  }
}
