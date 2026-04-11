import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_assistant/config/app_config.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/models/post_models.dart';
import 'package:pet_assistant/services/cloudflare_storage_service.dart';
import 'package:pet_assistant/widgets/s3_cached_image.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    dotenv.loadFromString(
      envString: '''
DEBUG=false
CLOUDFLARE_PUBLIC_URL_COMMUNITY=https://cdn.example.com/community
CLOUDFLARE_PUBLIC_URL_COMMUNITY_DEV=https://cdn-dev.example.com/community
CLOUDFLARE_PUBLIC_URL_CHATS=https://cdn.example.com/chats
CLOUDFLARE_PUBLIC_URL_CHATS_DEV=https://cdn-dev.example.com/chats
''',
    );
  });

  group('AppConfig storage resolution', () {
    test('maps logical community bucket to prod and dev bucket names', () {
      expect(
        AppConfig.resolveStorageBucketName(
          AppConstants.communityStorageBucket,
          debugOverride: false,
        ),
        'community',
      );
      expect(
        AppConfig.resolveStorageBucketName(
          AppConstants.communityStorageBucket,
          debugOverride: true,
        ),
        'community-dev',
      );
    });

    test('maps logical chat bucket to prod and dev bucket names', () {
      expect(
        AppConfig.resolveStorageBucketName(
          AppConstants.chatStorageBucket,
          debugOverride: false,
        ),
        'chats',
      );
      expect(
        AppConfig.resolveStorageBucketName(
          AppConstants.chatStorageBucket,
          debugOverride: true,
        ),
        'chats-dev',
      );
    });
  });

  group('CloudflareStorageService.buildPublicUrl', () {
    test('builds community URLs for prod and dev', () {
      expect(
        CloudflareStorageService.buildPublicUrl(
          bucket: AppConstants.communityStorageBucket,
          relativePath: 'posts/5/10/1.webp',
          debugOverride: false,
        ),
        'https://cdn.example.com/community/posts/5/10/1.webp',
      );
      expect(
        CloudflareStorageService.buildPublicUrl(
          bucket: AppConstants.communityStorageBucket,
          relativePath: 'posts/5/10/1.webp',
          debugOverride: true,
        ),
        'https://cdn-dev.example.com/community/posts/5/10/1.webp',
      );
    });

    test('builds chat URLs for prod and dev', () {
      expect(
        CloudflareStorageService.buildPublicUrl(
          bucket: AppConstants.chatStorageBucket,
          relativePath: '2/1775756237946.jpg',
          debugOverride: false,
        ),
        'https://cdn.example.com/chats/2/1775756237946.jpg',
      );
      expect(
        CloudflareStorageService.buildPublicUrl(
          bucket: AppConstants.chatStorageBucket,
          relativePath: '2/1775756237946.jpg',
          debugOverride: true,
        ),
        'https://cdn-dev.example.com/chats/2/1775756237946.jpg',
      );
    });

    test('detects logical bucket correctly for legacy and R2 URLs', () {
      expect(
        CloudflareStorageService.resolveLogicalBucketFromReference(
          'https://old.supabase.co/storage/v1/object/public/community/posts/5/10/1.webp',
        ),
        AppConstants.communityStorageBucket,
      );
      expect(
        CloudflareStorageService.resolveLogicalBucketFromReference(
          'https://old.supabase.co/storage/v1/object/public/chat/2/1775756237946.jpg',
        ),
        AppConstants.chatStorageBucket,
      );
      expect(
        CloudflareStorageService.resolveLogicalBucketFromReference(
          'https://cdn-dev.example.com/chats/2/1775756237946.jpg',
        ),
        AppConstants.chatStorageBucket,
      );
    });
  });

  group('S3CachedImage.cacheKey', () {
    test('separates cache entries by bucket', () {
      final media = PostMedia(
        url: '2/1775756237946.jpg',
        storage: AppConstants.mediaStorageR2,
      );

      expect(
        S3CachedImage.cacheKey(
          bucket: AppConstants.communityStorageBucket,
          media: media,
        ),
        isNot(
          S3CachedImage.cacheKey(
            bucket: AppConstants.chatStorageBucket,
            media: media,
          ),
        ),
      );
    });
  });
}
