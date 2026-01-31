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
import '../../core/utils/ui.dart';
import '../../viewmodels/providers/theme_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/supabase_image.dart';
import '../../widgets/translated_text.dart';

class ImageViewerScreen extends StatelessWidget {
  final String imageReference;

  const ImageViewerScreen({
    super.key,
    required this.imageReference,
  });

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
              child: InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                panEnabled: true,
                scaleEnabled: true,
                child: SupabaseImage(
                  imageReference: imageReference,
                  bucket: AppConstants.communityStorageBucket,
                  fit: BoxFit.contain,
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
        'supabase_$imageReference',
      );

      if (cachedFile != null && cachedFile.file.existsSync()) {
        final imageBytes = await cachedFile.file.readAsBytes();
        final fileName = imageReference.split('/').last;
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
