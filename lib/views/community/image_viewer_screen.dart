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
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/supabase_image.dart';
import '../../widgets/translated_text.dart';

class ImageViewerScreen extends StatefulWidget {
  final String imageReference;

  const ImageViewerScreen({
    super.key,
    required this.imageReference,
  });

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformationController =
      TransformationController();
  late AnimationController _animationController;
  late Animation<Matrix4> _animation;
  double _verticalDragOffset = 0.0;
  bool _isDraggingVertically = false;
  static const double _dismissDragThreshold = 48.0;

  @override
  void initState() {
    super.initState();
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
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  void _handleDoubleTap(TapDownDetails details) {
    final position = details.localPosition;

    final currentValue = _transformationController.value;
    final currentScale = _getScale(currentValue);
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

  void _onInteractionStart(ScaleStartDetails details) {
    _isDraggingVertically = true;
    _verticalDragOffset = 0.0;
  }

  void _onInteractionUpdate(ScaleUpdateDetails details) {
    final currentScale = _getScale(_transformationController.value);
    if (currentScale > 1.05) return;

    setState(() {
      _verticalDragOffset += details.focalPointDelta.dy;
      _verticalDragOffset = _verticalDragOffset.clamp(-220.0, 220.0);
    });
  }

  void _onInteractionEnd(ScaleEndDetails details) {
    _isDraggingVertically = false;

    if (_verticalDragOffset.abs() >= _dismissDragThreshold) {
      if (!mounted) return;
      AppRouter.pop(context);
      return;
    }

    if (_verticalDragOffset == 0) return;

    setState(() {
      _verticalDragOffset = 0.0;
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
            ),
            Expanded(
              child: AnimatedContainer(
                duration: _isDraggingVertically
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                transform: Matrix4.translationValues(0, _verticalDragOffset, 0),
                child: InteractiveViewer(
                  transformationController: _transformationController,
                  minScale: 1.0,
                  maxScale: 4.0,
                  panEnabled: true,
                  scaleEnabled: true,
                  onInteractionStart: _onInteractionStart,
                  onInteractionUpdate: _onInteractionUpdate,
                  onInteractionEnd: _onInteractionEnd,
                  child: GestureDetector(
                    onDoubleTapDown: _handleDoubleTap,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Hero(
                          tag: 'image_${widget.imageReference}',
                          child: SupabaseImage(
                            key: Key(widget.imageReference),
                            imageReference: widget.imageReference,
                            bucket: AppConstants.communityStorageBucket,
                          ),
                        ),
                      ],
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

  Widget _buildMoreMenu(BuildContext context, BaseTheme theme) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: Colors.white, size: 26.d),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radius10Px),
      ),
      color: theme.surface,
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'save',
          child: TranslatedText(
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

      final cachedFile = await cacheManager.getFileFromCache(
        'supabase_${widget.imageReference}',
      );

      if (cachedFile != null && cachedFile.file.existsSync()) {
        final imageBytes = await cachedFile.file.readAsBytes();
        final fileName = widget.imageReference.split('/').last;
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
