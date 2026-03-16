import 'dart:async';
import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pet_assistant/core/constants/app_constants.dart';
import 'package:pet_assistant/core/constants/view_constants.dart';
import 'package:pet_assistant/core/resources/custom_exceptions.dart';
import 'package:pet_assistant/core/utils/helpers.dart';
import 'package:pet_assistant/models/post_models.dart';
import 'package:video_compress/video_compress.dart';

mixin ImageEditorMixin {
  static const int _mediaGenerationRetryCount = 2;
  static const int _readyFilePollCount = 10;
  static const Duration _readyFilePollDelay = Duration(milliseconds: 250);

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
    final mediaInfo = await VideoCompress.getMediaInfo(videoPath);
    return mediaInfo.duration?.toInt();
  }

  Future<PostMediaUpload> prepareVideoForPost({
    required String videoPath,
    String? existingThumbnailPath,
  }) async {
    final originalVideoFile = File(videoPath);
    final mediaInfo = await VideoCompress.getMediaInfo(videoPath);
    final durationMs = (mediaInfo.duration ?? 0).toInt();

    if (durationMs > AppConstants.maxVideoDurationMs) {
      throw CustomException(
        type: CustomExceptionType.errorMessageFromServer,
        message: ViewConstants.videoTooLong,
      );
    }

    final compressedInfo = await _compressVideoSafely(videoPath);
    final compressedFile = await _resolveCompressedVideoFile(
      compressedInfo,
      originalVideoFile,
    );
    final thumbnailFile = await _resolveThumbnailFile(
      videoPath: videoPath,
      existingThumbnailPath: existingThumbnailPath,
    );

    final preparedVideoFile = await _copyToStableTempFile(
      sourceFile: compressedFile,
      prefix: 'post_video',
      fallbackExtension: '.mp4',
    );
    final preparedThumbnailFile = await _copyToStableTempFile(
      sourceFile: thumbnailFile,
      prefix: 'post_video_thumb',
      fallbackExtension: '.jpg',
    );

    unawaited(VideoCompress.deleteAllCache());

    return PostMediaUpload(
      originalPath: videoPath,
      localFilePath: preparedVideoFile.path,
      width: compressedInfo?.width?.toInt() ?? mediaInfo.width?.toInt(),
      height: compressedInfo?.height?.toInt() ?? mediaInfo.height?.toInt(),
      type: AppConstants.mediaTypeVideo,
      thumbnailLocalPath: preparedThumbnailFile.path,
    );
  }

  Future<String> prepareVideoPreviewThumbnail({
    required String videoPath,
  }) async {
    final thumbnailFile = await VideoCompress.getFileThumbnail(
      videoPath,
      quality: 70,
    );

    if (!thumbnailFile.existsSync()) {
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

  Future<MediaInfo?> _compressVideoSafely(String videoPath) async {
    MediaInfo? compressedInfo;

    for (int attempt = 0; attempt < _mediaGenerationRetryCount; attempt++) {
      try {
        compressedInfo = await VideoCompress.compressVideo(
          videoPath,
          quality: VideoQuality.MediumQuality,
          deleteOrigin: false,
          includeAudio: true,
          frameRate: 30,
        );
      } catch (e) {
        printLog('[ImageEditorMixin] Error compressing video: $e');
        compressedInfo = null;
      }

      final readyCompressedFile = await _waitForReadyFile(
        _fileFromMediaInfo(compressedInfo),
      );
      if (readyCompressedFile != null) {
        return compressedInfo;
      }

      await VideoCompress.deleteAllCache();
    }

    return compressedInfo;
  }

  Future<File> _resolveCompressedVideoFile(
    MediaInfo? compressedInfo,
    File originalVideoFile,
  ) async {
    final readyCompressedFile = await _waitForReadyFile(
      _fileFromMediaInfo(compressedInfo),
    );
    if (readyCompressedFile != null) {
      return readyCompressedFile;
    }

    final readyOriginalFile = await _waitForReadyFile(originalVideoFile);
    if (readyOriginalFile != null) {
      return readyOriginalFile;
    }

    throw CustomException(
      type: CustomExceptionType.errorMessageFromServer,
      message: ViewConstants.somethingWentWrong,
    );
  }

  Future<File> _resolveThumbnailFile({
    required String videoPath,
    String? existingThumbnailPath,
  }) async {
    if (existingThumbnailPath != null) {
      final readyExistingThumbnail = await _waitForReadyFile(
        File(existingThumbnailPath),
      );
      if (readyExistingThumbnail != null) {
        return readyExistingThumbnail;
      }
    }

    for (int attempt = 0; attempt < _mediaGenerationRetryCount; attempt++) {
      try {
        final generatedThumbnail = await VideoCompress.getFileThumbnail(
          videoPath,
          quality: 70,
        );
        final readyThumbnail = await _waitForReadyFile(generatedThumbnail);
        if (readyThumbnail != null) {
          return readyThumbnail;
        }
      } catch (e) {
        printLog('[ImageEditorMixin] Error generating thumbnail: $e');
      }

      await VideoCompress.deleteAllCache();
    }

    throw CustomException(
      type: CustomExceptionType.errorMessageFromServer,
      message: ViewConstants.somethingWentWrong,
    );
  }

  File? _fileFromMediaInfo(MediaInfo? mediaInfo) {
    final file = mediaInfo?.file;
    if (file != null) {
      return file;
    }

    final mediaPath = mediaInfo?.path;
    if (mediaPath == null || mediaPath.isEmpty) {
      return null;
    }

    return File(mediaPath);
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
}
