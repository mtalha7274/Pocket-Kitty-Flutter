import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';
import '../models/storage_aware_media.dart';
import 'cloudflare_storage_service.dart';

enum MediaUrlSource {
  direct,
  supabase,
  r2,
}

class MediaUrlResolver {
  static const Duration _legacyChatSignedUrlTtl = Duration(days: 30);

  static MediaUrlSource resolveSource({
    required String url,
    required String? storage,
  }) {
    if (CloudflareStorageService.isRemoteUrl(url)) {
      return MediaUrlSource.direct;
    }

    if (storage?.trim().toLowerCase() == AppConstants.mediaStorageR2) {
      return MediaUrlSource.r2;
    }

    return MediaUrlSource.supabase;
  }

  static MediaUrlSource resolveSourceForMedia(StorageAwareMedia media) {
    return resolveSource(
      url: media.url,
      storage: media.storage,
    );
  }

  static Future<String> resolveUrl({
    required StorageAwareMedia media,
    required String bucket,
  }) async {
    final normalizedUrl = media.url.trim();
    switch (resolveSourceForMedia(media)) {
      case MediaUrlSource.direct:
        return normalizedUrl;
      case MediaUrlSource.r2:
        return CloudflareStorageService.buildPublicUrl(
          bucket: bucket,
          relativePath: normalizedUrl,
        );
      case MediaUrlSource.supabase:
        return _resolveLegacySupabaseUrl(
          bucket: bucket,
          relativePath: normalizedUrl,
        );
    }
  }

  static Future<String> _resolveLegacySupabaseUrl({
    required String bucket,
    required String relativePath,
  }) async {
    final supabase = Supabase.instance.client;
    if (bucket == AppConstants.communityStorageBucket) {
      return supabase.storage.from(bucket).getPublicUrl(relativePath);
    }

    return supabase.storage.from(bucket).createSignedUrl(
          relativePath,
          _legacyChatSignedUrlTtl.inSeconds,
        );
  }
}
