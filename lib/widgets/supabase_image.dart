import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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

class _SupabaseImageState extends State<SupabaseImage>
    with SingleTickerProviderStateMixin {
  String? _signedUrl;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isFromCache = false;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  static final CacheManager _cacheManager = CacheManager(
    Config(
      'supabase_images',
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 200,
    ),
  );

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    _loadImage();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadImage() async {
    try {
      final cachedFile = await _cacheManager.getFileFromCache(
        'supabase_${widget.imageReference}',
      );

      if (cachedFile != null && cachedFile.file.existsSync()) {
        setState(() {
          _signedUrl = cachedFile.file.path;
          _isLoading = false;
          _isFromCache = true;
        });
        _fadeController.value = 1.0;
        return;
      }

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

      if (mounted) {
        setState(() {
          _signedUrl = fileInfo.file.path;
          _isLoading = false;
          _isFromCache = false;
        });
        _fadeController.forward();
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

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;

    if (_hasError) {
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

    if (_isLoading || _signedUrl == null) {
      return widget.placeholder ??
          Container(
            width: widget.width,
            height: widget.height ?? 200.h,
            color: theme.dividerColor,
            child: Center(
              child: CircularProgressIndicator(
                color: theme.primary,
              ),
            ),
          );
    }

    final imageWidget = Image.file(
      File(_signedUrl!),
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      errorBuilder: (context, error, stackTrace) {
        return widget.errorWidget ??
            Container(
              width: widget.width,
              height: widget.height ?? 200.h,
              color: theme.dividerColor,
              child: Center(
                child: Icon(Icons.broken_image, color: theme.subText),
              ),
            );
      },
    );

    if (_isFromCache) {
      return imageWidget;
    }

    return FadeTransition(
      opacity: _fadeAnimation,
      child: imageWidget,
    );
  }
}
