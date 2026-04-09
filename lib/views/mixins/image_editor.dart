import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/resources/custom_exceptions.dart';
import 'package:pet_assistant/core/utils/helpers.dart';
import 'package:pet_assistant/models/post_models.dart';
import 'package:v_video_compressor/v_video_compressor.dart';

mixin ImageEditorMixin {
  static const int _readyFilePollCount = 10;
  static const Duration _readyFilePollDelay = Duration(milliseconds: 250);
  static const int _skipVideoCompressionBelowBytes = 15 * 1024 * 1024;

  Future<File> compressImage(File file) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final name = path.basenameWithoutExtension(file.path);
      final targetPath = path.join(
        tempDir.path,
        '${name}_compressed_${DateTime.now().millisecondsSinceEpoch}.webp',
      );

      var result = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: 60,
        minWidth: 1080,
        minHeight: 1080,
        format: CompressFormat.webp,
      );

      if (result == null) return file;

      final originalSize = await file.length();
      final compressedSize = await result.length();

      printLog(
          "[ImageEditorMixin] originalSize: $originalSize, compressedSize: $compressedSize");

      if (compressedSize >= originalSize) {
        return file;
      }

      return File(result.path);
    } catch (e) {
      printLog("[ImageEditorMixin] Error compressing image: $e");
      return file;
    }
  }

  Future<int?> getVideoDurationMs(String videoPath) async {
    final compressor = VVideoCompressor();
    final videoInfo = await compressor.getVideoInfo(videoPath);

    if (videoInfo == null) return null;
    return videoInfo.durationMillis;
  }

  Future<PostMediaUpload> prepareVideoForPost({
    required String videoPath,
    String? existingThumbnailPath,
    void Function(double progress)? onCompressionProgress,
  }) async {
    final originalVideoFile = File(videoPath);
    final compressor = VVideoCompressor();
    final mediaInfo = await compressor.getVideoInfo(videoPath);

    if (mediaInfo == null) {
      throw CustomException(
        type: CustomExceptionType.errorMessageFromServer,
        message: ViewConstants.somethingWentWrong,
      );
    }

    final durationMs = mediaInfo.durationMillis;

    if (durationMs > AppConstants.maxVideoDurationMs) {
      throw CustomException(
        type: CustomExceptionType.errorMessageFromServer,
        message: ViewConstants.videoTooLong,
      );
    }

    final compressedFile = await _compressVideoSafely(
      videoPath: videoPath,
      compressor: compressor,
      onCompressionProgress: onCompressionProgress,
    );
    final compressedInfo = await compressor.getVideoInfo(compressedFile.path);
    final thumbnailFile = await _resolveThumbnailFile(
      videoPath: videoPath,
      existingThumbnailPath: existingThumbnailPath,
      compressor: compressor,
    );

    final preparedVideoFile = compressedFile.path == originalVideoFile.path
        ? compressedFile
        : await _copyToStableTempFile(
            sourceFile: compressedFile,
            prefix: 'post_video',
            fallbackExtension: '.mp4',
          );
    final preparedThumbnailFile = await _copyToStableTempFile(
      sourceFile: thumbnailFile,
      prefix: 'post_video_thumb',
      fallbackExtension: '.jpg',
    );
    final thumbnailDimensions =
        await _readImageDimensions(preparedThumbnailFile);

    return PostMediaUpload(
      originalPath: videoPath,
      localFilePath: preparedVideoFile.path,
      width: compressedInfo?.width ?? mediaInfo.width,
      height: compressedInfo?.height ?? mediaInfo.height,
      type: AppConstants.mediaTypeVideo,
      thumbnailLocalPath: preparedThumbnailFile.path,
      thumbnailHeight: thumbnailDimensions?.height,
      thumbnailWidth: thumbnailDimensions?.width,
    );
  }

  Future<String> prepareVideoPreviewThumbnail({
    required String videoPath,
  }) async {
    final compressor = VVideoCompressor();
    final thumbnailFile = await _generateThumbnailFile(
      videoPath: videoPath,
      compressor: compressor,
    );

    if (thumbnailFile == null) {
      printLog(
        '[ImageEditorMixin] Failed to generate preview thumbnail for: $videoPath',
      );
      throw CustomException(
        type: CustomExceptionType.errorMessageFromServer,
        message: ViewConstants.somethingWentWrong,
      );
    }

    final persistedThumbnail = await _copyToStableTempFile(
      sourceFile: thumbnailFile,
      prefix: 'post_video_preview',
      fallbackExtension: '.jpg',
    );

    return persistedThumbnail.path;
  }

  Future<File> _compressVideoSafely({
    required String videoPath,
    required VVideoCompressor compressor,
    void Function(double progress)? onCompressionProgress,
  }) async {
    final inputFile = File(videoPath);
    final inputSize = await inputFile.length();
    final stopwatch = Stopwatch()..start();
    final tempDir = await getTemporaryDirectory();
    final outputPath = path.join(
      tempDir.path,
      'compressed_${DateTime.now().millisecondsSinceEpoch}.mp4',
    );

    printLog(
      '[ImageEditorMixin] Starting video compression. inputSize: $inputSize, inputPath: $videoPath',
    );

    if (inputSize < _skipVideoCompressionBelowBytes) {
      printLog(
        '[ImageEditorMixin] Skipped video compression for small file. inputSize: $inputSize, elapsedMs: ${stopwatch.elapsedMilliseconds}',
      );
      onCompressionProgress?.call(1.0);
      return inputFile;
    }

    try {
      final result = await compressor.compressVideo(
        videoPath,
        VVideoCompressionConfig(
          quality: VVideoCompressQuality.medium,
          outputPath: outputPath,
          advanced: const VVideoAdvancedConfig(
            autoCorrectOrientation: true,
            frameRate: 30.0,
            audioBitrate: 128000,
          ),
        ),
        onProgress: (progress) {
          printLog(
            '[ImageEditorMixin] Video compression progress: ${(progress * 100).toStringAsFixed(1)}%',
          );
          onCompressionProgress?.call(progress.clamp(0.0, 1.0));
        },
      );

      if (result == null) {
        printLog(
          '[ImageEditorMixin] Video compression returned null result. inputSize: $inputSize, elapsedMs: ${stopwatch.elapsedMilliseconds}',
        );
        return inputFile;
      }

      final compressedPath = result.compressedFilePath;
      if (compressedPath.isEmpty) {
        printLog(
          '[ImageEditorMixin] Video compression missing output path. inputSize: $inputSize, elapsedMs: ${stopwatch.elapsedMilliseconds}',
        );
        return inputFile;
      }

      final readyOutputFile = await _waitForReadyFile(File(compressedPath));
      if (readyOutputFile == null) {
        printLog(
          '[ImageEditorMixin] Video compression output was not ready. inputSize: $inputSize, elapsedMs: ${stopwatch.elapsedMilliseconds}',
        );
        return inputFile;
      }

      final outputSize = await readyOutputFile.length();
      printLog(
        '[ImageEditorMixin] Video compression success. inputSize: $inputSize, outputSize: $outputSize, spaceSaved: ${result.spaceSavedFormatted}, duration: ${result.timeTakenFormatted}',
      );
      return readyOutputFile;
    } catch (e) {
      printLog('[ImageEditorMixin] Error compressing video: $e');
    }

    printLog(
      '[ImageEditorMixin] Falling back to original video after compression failure. inputSize: $inputSize, elapsedMs: ${stopwatch.elapsedMilliseconds}',
    );
    return inputFile;
  }

  Future<File> _resolveThumbnailFile({
    required String videoPath,
    String? existingThumbnailPath,
    required VVideoCompressor compressor,
  }) async {
    if (existingThumbnailPath != null) {
      final readyExistingThumbnail = await _waitForReadyFile(
        File(existingThumbnailPath),
      );
      if (readyExistingThumbnail != null) {
        return readyExistingThumbnail;
      }
    }

    final generatedThumbnail = await _generateThumbnailFile(
      videoPath: videoPath,
      compressor: compressor,
    );
    if (generatedThumbnail != null) {
      return generatedThumbnail;
    }

    throw CustomException(
      type: CustomExceptionType.errorMessageFromServer,
      message: ViewConstants.somethingWentWrong,
    );
  }

  Future<File?> _generateThumbnailFile({
    required String videoPath,
    required VVideoCompressor compressor,
  }) async {
    try {
      final thumbnail = await compressor.getVideoThumbnail(
        videoPath,
        const VVideoThumbnailConfig(
          timeMs: 0,
          maxWidth: 1280,
          maxHeight: 720,
          format: VThumbnailFormat.jpeg,
          quality: 85,
        ),
      );

      if (thumbnail == null) {
        printLog(
          '[ImageEditorMixin] Thumbnail generation returned null for: $videoPath',
        );
        return null;
      }

      final thumbnailPath = thumbnail.thumbnailPath;
      if (thumbnailPath.isEmpty) {
        printLog(
          '[ImageEditorMixin] Thumbnail generation returned empty path for: $videoPath',
        );
        return null;
      }

      return _waitForReadyFile(File(thumbnailPath));
    } catch (e) {
      printLog('[ImageEditorMixin] Error generating thumbnail: $e');
      return null;
    }
  }

  Future<File?> _waitForReadyFile(File? file) async {
    if (file == null) return null;

    for (int attempt = 0; attempt < _readyFilePollCount; attempt++) {
      try {
        if (await file.exists() && await file.length() > 0) {
          return file;
        }
      } catch (_) {}

      if (attempt < _readyFilePollCount - 1) {
        await Future.delayed(_readyFilePollDelay);
      }
    }

    return null;
  }

  Future<File> _copyToStableTempFile({
    required File sourceFile,
    required String prefix,
    required String fallbackExtension,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final extension = path.extension(sourceFile.path).toLowerCase();
    final normalizedExtension =
        extension.isEmpty ? fallbackExtension : extension;
    final targetPath = path.join(
      tempDir.path,
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}$normalizedExtension',
    );

    return sourceFile.copy(targetPath);
  }

  Future<_ImageDimensions?> _readImageDimensions(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final dimensions = _ImageDimensions(
        width: frame.image.width,
        height: frame.image.height,
      );
      frame.image.dispose();
      return dimensions;
    } catch (e) {
      printLog('[ImageEditorMixin] Error reading image dimensions: $e');
      return null;
    }
  }
}

class _ImageDimensions {
  final int width;
  final int height;

  const _ImageDimensions({
    required this.width,
    required this.height,
  });
}
