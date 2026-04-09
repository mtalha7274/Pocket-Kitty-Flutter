import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:provider/provider.dart';

import '../../config/router/app_router.dart';
import '../../config/theme/base.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/view_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../core/utils/helpers.dart';
import '../../core/utils/ui_utils.dart';
import '../../models/storage_aware_media.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/s3_cached_image.dart';

class ImageViewerScreen extends StatefulWidget {
  final List<StorageAwareMedia> mediaItems;
  final int initialIndex;
  final String heroTagPrefix;
  final String bucket;

  ImageViewerScreen({
    super.key,
    StorageAwareMedia? mediaItem,
    List<StorageAwareMedia>? mediaItems,
    this.initialIndex = 0,
    this.heroTagPrefix = 'image_',
    this.bucket = AppConstants.communityStorageBucket,
  })  : assert(
          mediaItem != null || (mediaItems != null && mediaItems.isNotEmpty),
        ),
        mediaItems =
            mediaItems ?? (mediaItem != null ? <StorageAwareMedia>[mediaItem] : const []);

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformationController =
      TransformationController();

  late final PageController _pageController;
  late AnimationController _animationController;
  late Animation<Matrix4> _animation;

  int _currentIndex = 0;
  int _displayIndex = 0;
  double _verticalDragOffset = 0.0;
  bool _isDraggingVertically = false;
  bool _isZoomed = false;
  int _activePointerCount = 0;
  Offset? _lastPointerPosition;
  double _accumulatedDx = 0.0;
  double _accumulatedDy = 0.0;

  static const double _dismissDragThreshold = 48.0;

  StorageAwareMedia get _currentMedia => widget.mediaItems[_currentIndex];

  @override
  void initState() {
    super.initState();

    final maxIndex = widget.mediaItems.length - 1;
    _currentIndex = widget.initialIndex.clamp(0, maxIndex);
    _displayIndex = _currentIndex;
    _pageController = PageController(initialPage: _currentIndex);

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _animation = Matrix4Tween(
      begin: _transformationController.value,
      end: Matrix4.identity(),
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _animation.addListener(() {
      _transformationController.value = _animation.value;
      _updateZoomState();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _pageController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  void _handleDoubleTap(TapDownDetails details) {
    final position = details.localPosition;

    final currentScale = _getScale(_transformationController.value);
    final isAtOriginalSize = (currentScale - 1.0).abs() < 0.1;

    Matrix4 endMatrix;

    if (isAtOriginalSize) {
      const double zoom = 2.0;
      endMatrix = Matrix4.identity()
        ..translateByDouble(
          -position.dx * (zoom - 1),
          -position.dy * (zoom - 1),
          0,
          1,
        )
        ..scaleByDouble(zoom, zoom, 1.0, 1.0);
    } else {
      endMatrix = Matrix4.identity();
    }

    _animation = Matrix4Tween(
      begin: _transformationController.value,
      end: endMatrix,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _animationController.forward(from: 0);
  }

  double _getScale(Matrix4 matrix) {
    final scaleX = math.sqrt(
      matrix.entry(0, 0) * matrix.entry(0, 0) +
          matrix.entry(1, 0) * matrix.entry(1, 0),
    );
    return scaleX;
  }

  void _updateZoomState() {
    final zoomed = _getScale(_transformationController.value) > 1.05;
    if (zoomed == _isZoomed) return;

    if (!mounted) return;
    setState(() {
      _isZoomed = zoomed;
    });
  }

  void _resetTransform() {
    _animationController.stop();
    _transformationController.value = Matrix4.identity();
  }

  void _onPageChanged(int index) {
    if (index == _displayIndex) return;
    setState(() {
      _displayIndex = index;
    });
  }

  bool _onPageScrollNotification(ScrollNotification notification) {
    if (notification is! ScrollEndNotification) return false;

    final page = _pageController.page;
    if (page == null) return false;

    final settledIndex = page.round().clamp(
          0,
          widget.mediaItems.length - 1,
        );
    final isSettled = (page - settledIndex).abs() < 0.0001;

    if (!isSettled || settledIndex == _currentIndex) return false;

    _resetTransform();
    setState(() {
      _currentIndex = settledIndex;
      _displayIndex = settledIndex;
      _verticalDragOffset = 0.0;
      _isDraggingVertically = false;
      _isZoomed = false;
    });

    return false;
  }

  void _onInteractionUpdate(ScaleUpdateDetails details) {
    _updateZoomState();
  }

  void _onInteractionEnd(ScaleEndDetails details) {
    _updateZoomState();
  }

  void _onPointerDown(PointerDownEvent event) {
    _activePointerCount++;
    if (_activePointerCount == 1) {
      _lastPointerPosition = event.position;
      _accumulatedDx = 0.0;
      _accumulatedDy = 0.0;
      _isDraggingVertically = false;
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (_activePointerCount != 1 || _isZoomed) return;

    final last = _lastPointerPosition;
    if (last == null) {
      _lastPointerPosition = event.position;
      return;
    }

    final delta = event.position - last;
    _lastPointerPosition = event.position;

    _accumulatedDx += delta.dx.abs();
    _accumulatedDy += delta.dy.abs();

    if (!_isDraggingVertically) {
      if (_accumulatedDy > _accumulatedDx + 6.0) {
        setState(() {
          _isDraggingVertically = true;
        });
      } else {
        return;
      }
    }

    setState(() {
      _verticalDragOffset += delta.dy;
      _verticalDragOffset = _verticalDragOffset.clamp(-220.0, 220.0);
    });
  }

  void _onPointerUpOrCancel(PointerEvent event) {
    if (_activePointerCount > 0) {
      _activePointerCount--;
    }

    if (_activePointerCount > 0) {
      return;
    }

    _lastPointerPosition = null;
    _accumulatedDx = 0.0;
    _accumulatedDy = 0.0;

    if (_isDraggingVertically &&
        _verticalDragOffset.abs() >= _dismissDragThreshold) {
      if (mounted) {
        Navigator.of(context).pop();
      }
      return;
    }

    setState(() {
      _verticalDragOffset = 0.0;
      _isDraggingVertically = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.read<ThemeProvider>().baseTheme;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(
              leftIcon: Icon(
                Icons.close,
                size: 26.d,
                color: Colors.white,
              ),
              onLeftTap: () => AppRouter.pop(context),
              rightAction: _buildMoreMenu(context, theme),
              showBottomBorder: false,
              title: '${_displayIndex + 1}/${widget.mediaItems.length}',
              titleColor: Colors.white,
            ),
            Expanded(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: _onPointerDown,
                onPointerMove: _onPointerMove,
                onPointerUp: _onPointerUpOrCancel,
                onPointerCancel: _onPointerUpOrCancel,
                child: AnimatedContainer(
                  duration: _isDraggingVertically
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  transform:
                      Matrix4.translationValues(0, _verticalDragOffset, 0),
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _onPageScrollNotification,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: widget.mediaItems.length,
                      onPageChanged: _onPageChanged,
                      itemBuilder: (context, index) {
                        final mediaItem = widget.mediaItems[index];
                        final isCurrentPage = index == _currentIndex;

                        if (!isCurrentPage) {
                          return _buildStaticImagePage(mediaItem);
                        }

                        return InteractiveViewer(
                          transformationController: _transformationController,
                          minScale: 1.0,
                          maxScale: 4.0,
                          panEnabled: true,
                          scaleEnabled: true,
                          onInteractionUpdate: _onInteractionUpdate,
                          onInteractionEnd: _onInteractionEnd,
                          child: GestureDetector(
                            onDoubleTapDown: _handleDoubleTap,
                            child: _buildStaticImagePage(mediaItem),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaticImagePage(StorageAwareMedia mediaItem) {
    return Center(
      child: Hero(
        tag: '${widget.heroTagPrefix}${mediaItem.url}',
        child: S3CachedImage(
          key: Key(mediaItem.url),
          media: mediaItem,
          bucket: widget.bucket,
        ),
      ),
    );
  }

  Widget _buildMoreMenu(BuildContext context, BaseTheme theme) {
    return PopupMenuButton<String>(
      icon: Padding(
        padding: EdgeInsets.only(right: AppConstants.gap8Px.w),
        child: Icon(Icons.more_vert, color: Colors.white, size: 26.d),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radius10Px),
      ),
      color: theme.surface,
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'save',
          child: Text(
            ViewConstants.saveImage,
            style: TextStyle(
              color: theme.primaryText,
              fontSize: AppConstants.font14Px.f,
            ),
          ),
        ),
      ],
      onSelected: (value) {
        if (value == 'save') {
          _saveImage(context);
        }
      },
    );
  }

  Future<void> _saveImage(BuildContext context) async {
    try {
      final cacheManager = CacheManager(
        Config(
          'supabase_images',
          stalePeriod: const Duration(days: 30),
          maxNrOfCacheObjects: 200,
        ),
      );

      final currentMedia = _currentMedia;

      final cachedFile = await cacheManager.getFileFromCache(
        S3CachedImage.cacheKey(
          bucket: widget.bucket,
          media: currentMedia,
        ),
      );

      if (cachedFile != null && cachedFile.file.existsSync()) {
        final imageBytes = await cachedFile.file.readAsBytes();
        final uri = Uri.tryParse(currentMedia.url);
        final fileName = uri != null && uri.pathSegments.isNotEmpty
            ? uri.pathSegments.last
            : currentMedia.url.split('/').last;
        final result = await ImageGallerySaverPlus.saveImage(
          imageBytes,
          quality: 100,
          name: fileName,
        );

        if (result != null && result['isSuccess'] == true && context.mounted) {
          showToast(ViewConstants.imageSaved);
        } else if (context.mounted) {
          showToast(ViewConstants.errorSavingImage);
        }
      } else if (context.mounted) {
        showToast(ViewConstants.errorSavingImage);
      }
    } catch (e) {
      printLog("[ImageViewerScreen] Error saving image: $e");
      if (context.mounted) {
        showToast(ViewConstants.errorSavingImage);
      }
    }
  }
}
