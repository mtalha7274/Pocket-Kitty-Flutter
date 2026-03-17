import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../models/post_models.dart';

class CommunityVideoControllerCache {
  CommunityVideoControllerCache._();

  static final CommunityVideoControllerCache instance =
      CommunityVideoControllerCache._();

  final Map<String, _CachedVideoController> _cache = {};

  List<MapEntry<int, PostMedia>> videoEntries(List<PostMedia> mediaItems) {
    return mediaItems
        .asMap()
        .entries
        .where((entry) => entry.value.isVideo)
        .toList();
  }

  MapEntry<int, PostMedia>? firstVideoEntry(List<PostMedia> mediaItems) {
    for (final entry in mediaItems.asMap().entries) {
      if (entry.value.isVideo) {
        return entry;
      }
    }
    return null;
  }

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

  Future<VideoPlayerController> acquireConfigured({
    required String bucket,
    required String storagePath,
    bool looping = false,
    double? volume,
    bool pause = true,
  }) async {
    final controller = await acquire(
      bucket: bucket,
      storagePath: storagePath,
    );

    if (pause) {
      await controller.pause();
    }
    await controller.setLooping(looping);
    if (volume != null) {
      await controller.setVolume(volume);
    }

    return controller;
  }

  VideoPlayerController? peek({
    required String bucket,
    required String storagePath,
  }) {
    return _cache[_cacheKey(bucket, storagePath)]?.controller;
  }

  VideoPlayerController? retainIfReady({
    required String bucket,
    required String storagePath,
  }) {
    final cached = _cache[_cacheKey(bucket, storagePath)];
    if (cached == null || !cached.controller.value.isInitialized) {
      return null;
    }

    cached.referenceCount += 1;
    return cached.controller;
  }

  Map<int, VideoPlayerController> retainReadyPostControllers({
    required String bucket,
    required List<PostMedia> mediaItems,
  }) {
    final controllers = <int, VideoPlayerController>{};

    for (final entry in videoEntries(mediaItems)) {
      final controller = retainIfReady(
        bucket: bucket,
        storagePath: entry.value.url,
      );
      if (controller != null) {
        controllers[entry.key] = controller;
      }
    }

    return controllers;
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

  void releaseAll({
    required String bucket,
    required Iterable<String> storagePaths,
  }) {
    for (final storagePath in storagePaths) {
      release(
        bucket: bucket,
        storagePath: storagePath,
      );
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
