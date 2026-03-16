import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

class CommunityVideoControllerCache {
  CommunityVideoControllerCache._();

  static final CommunityVideoControllerCache instance =
      CommunityVideoControllerCache._();

  final Map<String, _CachedVideoController> _cache = {};

  Future<VideoPlayerController> acquire({
    required String bucket,
    required String storagePath,
  }) async {
    final key = _cacheKey(bucket, storagePath);
    final cached = _cache.putIfAbsent(
      key,
      () => _CachedVideoController(
        controller: VideoPlayerController.networkUrl(
          Uri.parse(
            Supabase.instance.client.storage
                .from(bucket)
                .getPublicUrl(storagePath),
          ),
        ),
      ),
    );

    cached.referenceCount += 1;

    try {
      cached.initializationFuture ??= cached.controller.initialize();
      await cached.initializationFuture;
      return cached.controller;
    } catch (_) {
      cached.referenceCount -= 1;
      if (cached.referenceCount <= 0) {
        cached.controller.dispose();
        _cache.remove(key);
      }
      rethrow;
    }
  }

  VideoPlayerController? peek({
    required String bucket,
    required String storagePath,
  }) {
    return _cache[_cacheKey(bucket, storagePath)]?.controller;
  }

  void release({
    required String bucket,
    required String storagePath,
  }) {
    final key = _cacheKey(bucket, storagePath);
    final cached = _cache[key];
    if (cached == null) return;

    cached.referenceCount -= 1;
    if (cached.referenceCount <= 0) {
      cached.controller.dispose();
      _cache.remove(key);
    }
  }

  String _cacheKey(String bucket, String storagePath) =>
      '$bucket::$storagePath';
}

class _CachedVideoController {
  final VideoPlayerController controller;
  Future<void>? initializationFuture;
  int referenceCount;

  _CachedVideoController({
    required this.controller,
  }) : referenceCount = 0;
}
