import 'package:path/path.dart' as path;

import '../constants/app_constants.dart';

class CommunityStoragePaths {
  static String postMedia({
    required int userId,
    required int postId,
    required int order,
    required String sourcePath,
    required String mediaType,
  }) {
    final extension = _normalizedExtension(
      sourcePath: sourcePath,
      fallbackExtension:
          mediaType == AppConstants.mediaTypeVideo ? '.mp4' : '.webp',
    );

    return 'posts/$userId/$postId/$order$extension';
  }

  static String postThumbnail({
    required int userId,
    required int postId,
    required int order,
    required String sourcePath,
  }) {
    final extension = _normalizedExtension(
      sourcePath: sourcePath,
      fallbackExtension: '.webp',
    );

    return 'posts/$userId/$postId/${order}_thumbnail$extension';
  }

  static String commentMedia({
    required int userId,
    required int commentId,
    required String sourcePath,
  }) {
    final extension = _normalizedExtension(
      sourcePath: sourcePath,
      fallbackExtension: '.webp',
    );

    return 'comments/$userId/$commentId/1$extension';
  }

  static String userAvatar({
    required int userId,
    required String sourcePath,
    String? version,
  }) {
    final extension = _normalizedExtension(
      sourcePath: sourcePath,
      fallbackExtension: '.webp',
    );

    final normalizedVersion = version?.trim();
    final versionSuffix = normalizedVersion == null || normalizedVersion.isEmpty
        ? ''
        : '_$normalizedVersion';

    return 'users/$userId/avatar$versionSuffix$extension';
  }

  static String _normalizedExtension({
    required String sourcePath,
    required String fallbackExtension,
  }) {
    final extension = path.extension(sourcePath).toLowerCase();
    return extension.isEmpty ? fallbackExtension : extension;
  }
}
