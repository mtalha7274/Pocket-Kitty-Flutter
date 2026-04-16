import 'dart:async';

import 'package:video_player/video_player.dart';

import '../../models/post_models.dart';
import '../../services/media_url_resolver.dart';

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
    required PostMedia mediaItem,
  }) async {
    final key = _cacheKey(bucket, mediaItem);
    final cached = _cache.putIfAbsent(
      key,
      _CachedVideoController.new,
    );

    cached.referenceCount += 1;

    try {
      cached.initializationFuture ??= () async {
        final mediaUrl = await MediaUrlResolver.resolveUrl(
          media: mediaItem,
          bucket: bucket,
        );
        cached.controller = VideoPlayerController.networkUrl(Uri.parse(mediaUrl));
        await cached.controller!.initialize();
      }();
      await cached.initializationFuture;
      return cached.controller!;
    } catch (_) {
      cached.referenceCount -= 1;
      if (cached.referenceCount <= 0) {
        cached.controller?.dispose();
        _cache.remove(key);
      }
      rethrow;
    }
  }

  Future<VideoPlayerController> acquireConfigured({
    required String bucket,
    required PostMedia mediaItem,
    bool looping = false,
    double? volume,
    bool pause = true,
  }) async {
    final controller = await acquire(
      bucket: bucket,
      mediaItem: mediaItem,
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
    required PostMedia mediaItem,
  }) {
    return _cache[_cacheKey(bucket, mediaItem)]?.controller;
  }

  VideoPlayerController? retainIfReady({
    required String bucket,
    required PostMedia mediaItem,
  }) {
    final cached = _cache[_cacheKey(bucket, mediaItem)];
    if (cached == null ||
        cached.controller == null ||
        !cached.controller!.value.isInitialized) {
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
        mediaItem: entry.value,
      );
      if (controller != null) {
        controllers[entry.key] = controller;
      }
    }

    return controllers;
  }

  void release({
    required String bucket,
    required PostMedia mediaItem,
  }) {
    final key = _cacheKey(bucket, mediaItem);
    final cached = _cache[key];
    if (cached == null) return;

    cached.referenceCount -= 1;
    if (cached.referenceCount <= 0) {
      cached.controller?.dispose();
      _cache.remove(key);
    }
  }

  void releaseAll({
    required String bucket,
    required Iterable<PostMedia> mediaItems,
  }) {
    for (final mediaItem in mediaItems) {
      release(
        bucket: bucket,
        mediaItem: mediaItem,
      );
    }
  }

  String _cacheKey(String bucket, PostMedia mediaItem) {
    final storageKey = mediaItem.storage?.trim().toLowerCase() ?? 'legacy';
    return '$bucket::$storageKey::${mediaItem.url}';
  }
}

class _CachedVideoController {
  VideoPlayerController? controller;
  Future<void>? initializationFuture;
  int referenceCount;

  _CachedVideoController() : referenceCount = 0;
}
