import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/theme/base.dart';
import '../core/extensions/int.dart';
import '../viewmodels/providers/theme_provider.dart';

enum SupabaseImageType {
  public,
  private,
}

class SupabaseImage extends StatefulWidget {
  final String imageReference;
  final String bucket;
  final SupabaseImageType imageType;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final Widget? errorWidget;

  const SupabaseImage({
    super.key,
    required this.imageReference,
    required this.bucket,
    this.imageType = SupabaseImageType.public,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
    this.errorWidget,
  });

  @override
  State<SupabaseImage> createState() => _SupabaseImageState();
}

class _SupabaseImageState extends State<SupabaseImage> {
  String? _signedUrl;
  bool _isLoading = true;
  bool _hasError = false;

  static final CacheManager _cacheManager = CacheManager(
    Config(
      'supabase_images',
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 200,
    ),
  );

  static final Map<String, String> _pathCache = {};

  @override
  void initState() {
    super.initState();
    _loadImageSync();
  }

  void _loadImageSync() {
    final cachedPath = _pathCache[widget.imageReference];
    if (cachedPath != null && File(cachedPath).existsSync()) {
      _signedUrl = cachedPath;
      _isLoading = false;
      return;
    }

    _cacheManager
        .getFileFromCache('supabase_${widget.imageReference}')
        .then((cachedFile) {
      if (cachedFile != null && cachedFile.file.existsSync()) {
        _pathCache[widget.imageReference] = cachedFile.file.path;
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
      final supabase = Supabase.instance.client;
      final String imageUrl;

      if (widget.imageType == SupabaseImageType.public) {
        imageUrl = supabase.storage
            .from(widget.bucket)
            .getPublicUrl(widget.imageReference);
      } else {
        imageUrl = await supabase.storage.from(widget.bucket).createSignedUrl(
              widget.imageReference,
              2592000,
            );
      }

      final fileInfo = await _cacheManager.downloadFile(
        imageUrl,
        key: 'supabase_${widget.imageReference}',
      );

      _pathCache[widget.imageReference] = fileInfo.file.path;
      if (mounted) {
        setState(() {
          _signedUrl = fileInfo.file.path;
          _isLoading = false;
        });
      }
    } catch (e) {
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
