import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:provider/provider.dart';

import '../config/theme/base.dart';
import '../core/extensions/int.dart';
import '../core/utils/helpers.dart';
import '../models/storage_aware_media.dart';
import '../services/media_url_resolver.dart';
import '../viewmodels/providers/theme_provider.dart';

class S3CachedImage extends StatefulWidget {
  final StorageAwareMedia media;
  final String bucket;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final Widget? errorWidget;

  const S3CachedImage({
    super.key,
    required this.media,
    required this.bucket,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
    this.errorWidget,
  });

  static final CacheManager cacheManager = CacheManager(
    Config(
      'remote_media',
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 200,
    ),
  );

  static String cacheIdentity({
    required String bucket,
    required StorageAwareMedia media,
  }) {
    final storageKey = media.storage?.trim().toLowerCase() ?? 'legacy';
    return '$bucket|$storageKey|${media.url.trim()}';
  }

  static String cacheKey({
    required String bucket,
    required StorageAwareMedia media,
  }) {
    return 'media_${bucket}_${media.storage ?? 'legacy'}_${media.url.trim()}';
  }

  @override
  State<S3CachedImage> createState() => _S3CachedImageState();
}

class _S3CachedImageState extends State<S3CachedImage> {
  String? _signedUrl;
  bool _isLoading = true;
  bool _hasError = false;

  static final Map<String, String> _pathCache = {};

  String get _cacheIdentity =>
      S3CachedImage.cacheIdentity(bucket: widget.bucket, media: widget.media);

  String get _cacheKey =>
      S3CachedImage.cacheKey(bucket: widget.bucket, media: widget.media);

  @override
  void initState() {
    super.initState();
    _loadImageSync();
  }

  void _loadImageSync() {
    final cachedPath = _pathCache[_cacheIdentity];
    if (cachedPath != null && File(cachedPath).existsSync()) {
      _signedUrl = cachedPath;
      _isLoading = false;
      return;
    }

    S3CachedImage.cacheManager.getFileFromCache(_cacheKey).then((cachedFile) {
      if (cachedFile != null && cachedFile.file.existsSync()) {
        _pathCache[_cacheIdentity] = cachedFile.file.path;
        if (mounted) {
          setState(() {
            _signedUrl = cachedFile.file.path;
            _isLoading = false;
          });
        }
      } else {
        _loadImage();
      }
    }).catchError((_) {
      _loadImage();
    });
  }

  Future<void> _loadImage() async {
    try {
      final imageUrl = await MediaUrlResolver.resolveUrl(
        media: widget.media,
        bucket: widget.bucket,
      );

      final fileInfo = await S3CachedImage.cacheManager.downloadFile(
        imageUrl,
        key: _cacheKey,
      );

      _pathCache[_cacheIdentity] = fileInfo.file.path;
      if (mounted) {
        setState(() {
          _signedUrl = fileInfo.file.path;
          _isLoading = false;
        });
      }
    } catch (e) {
      printLog('[S3CachedImage] Error loading image: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildPlaceholder(BaseTheme theme) {
    return widget.placeholder ??
        Container(
          width: widget.width,
          height: widget.height ?? 200.h,
          color: theme.dividerColor,
        );
  }

  Widget _buildErrorWidget(BaseTheme theme) {
    return widget.errorWidget ??
        Container(
          width: widget.width,
          height: widget.height ?? 200.h,
          color: theme.dividerColor,
          child: Center(
            child: Icon(Icons.broken_image, color: theme.subText),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;
    final placeholder = _buildPlaceholder(theme);
    final errorWidget = _buildErrorWidget(theme);

    if (_hasError) {
      return errorWidget;
    }

    if (_isLoading || _signedUrl == null) {
      return placeholder;
    }

    return Image.file(
      File(_signedUrl!),
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) {
          return child;
        }
        return placeholder;
      },
      errorBuilder: (context, error, stackTrace) {
        return errorWidget;
      },
    );
  }
}
