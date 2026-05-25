import 'package:cloud_functions/cloud_functions.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../core/constants/app_constants.dart';
import '../core/services/auth_session_store.dart';
import '../injection_container.dart';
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
        if (bucket == AppConstants.chatStorageBucket) {
          return _resolveSignedR2Url(
            bucket: bucket,
            relativePath: normalizedUrl,
          );
        }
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

  static Future<String> _resolveSignedR2Url({
    required String bucket,
    required String relativePath,
  }) async {
    final callable = FirebaseFunctions.instance.httpsCallable(
      AppConfig.generateR2SignedUrl,
    );
    final normalizedPath = relativePath.trim().replaceFirst(RegExp(r'^/+'), '');

    try {
      final result = await callable.call({
        'bucket': bucket,
        'filePath': normalizedPath,
        'supabaseAccessToken': await _requireSupabaseAccessToken(),
      });
      return _readRequiredString(_coerceMap(result.data), 'signedUrl');
    } on FirebaseFunctionsException catch (error) {
      if (error.code != 'unauthenticated') {
        rethrow;
      }

      final result = await callable.call({
        'bucket': bucket,
        'filePath': normalizedPath,
        'supabaseAccessToken': await _requireSupabaseAccessToken(
          forceRefresh: true,
        ),
      });
      return _readRequiredString(_coerceMap(result.data), 'signedUrl');
    }
  }

  static Future<String> _requireSupabaseAccessToken({
    bool forceRefresh = false,
  }) async {
    final supabase = Supabase.instance.client;
    final authSessionStore = _resolveAuthSessionStore();
    var session = authSessionStore?.session ?? supabase.auth.currentSession;
    if (session == null) {
      throw StateError('Missing active Supabase session.');
    }

    if (forceRefresh || session.isExpired) {
      final refreshedAuth = await supabase.auth.refreshSession();
      session = refreshedAuth.session ?? supabase.auth.currentSession;
      authSessionStore?.updateSession(session);
    }

    final accessToken = session?.accessToken.trim();
    if (accessToken == null || accessToken.isEmpty) {
      throw StateError('Missing active Supabase session.');
    }

    return accessToken;
  }

  static AuthSessionStore? _resolveAuthSessionStore() {
    if (!sl.isRegistered<AuthSessionStore>()) {
      return null;
    }

    return sl<AuthSessionStore>();
  }

  static Map<String, dynamic> _coerceMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    throw StateError('Unexpected callable response payload: $value');
  }

  static String _readRequiredString(
    Map<String, dynamic> payload,
    String key,
  ) {
    final value = payload[key]?.toString().trim();
    if (value == null || value.isEmpty) {
      throw StateError('Missing $key from signed R2 URL response.');
    }

    return value;
  }
}
