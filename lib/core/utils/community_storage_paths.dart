import 'package:path/path.dart' as path;

import '../constants/app_constants.dart';
import 'storage_path_hasher.dart';

class CommunityStoragePaths {
  static String postMedia({
    required String authId,
    required int postId,
    required int order,
    required String sourcePath,
    required String mediaType,
  }) {
    final hashedAuthId = StoragePathHasher.hash(authId);
    final extension = _normalizedExtension(
      sourcePath: sourcePath,
      fallbackExtension:
          mediaType == AppConstants.mediaTypeVideo ? '.mp4' : '.webp',
    );

    return 'posts/$hashedAuthId/$postId/$order$extension';
  }

  static String postThumbnail({
    required String authId,
    required int postId,
    required int order,
    required String sourcePath,
  }) {
    final hashedAuthId = StoragePathHasher.hash(authId);
    final extension = _normalizedExtension(
      sourcePath: sourcePath,
      fallbackExtension: '.webp',
    );

    return 'posts/$hashedAuthId/$postId/${order}_thumbnail$extension';
  }

  static String commentMedia({
    required String authId,
    required int commentId,
    required String sourcePath,
  }) {
    final hashedAuthId = StoragePathHasher.hash(authId);
    final extension = _normalizedExtension(
      sourcePath: sourcePath,
      fallbackExtension: '.webp',
    );

    return 'comments/$hashedAuthId/$commentId/1$extension';
  }

  static String postDraftMedia({
    required String authId,
    required String draftId,
  }) {
    final hashedAuthId = StoragePathHasher.hash(authId);
    return 'posts/$hashedAuthId/drafts/$draftId/media';
  }

  static String postDraftThumbnail({
    required String authId,
    required String draftId,
  }) {
    final hashedAuthId = StoragePathHasher.hash(authId);
    return 'posts/$hashedAuthId/drafts/$draftId/thumbnail';
  }

  static String commentDraftMedia({
    required String authId,
    required String draftId,
  }) {
    final hashedAuthId = StoragePathHasher.hash(authId);
    return 'comments/$hashedAuthId/drafts/$draftId/media';
  }

  static String userAvatar({
    required String authId,
    required String sourcePath,
    String? version,
  }) {
    final hashedAuthId = StoragePathHasher.hash(authId);
    final extension = _normalizedExtension(
      sourcePath: sourcePath,
      fallbackExtension: '.webp',
    );

    final normalizedVersion = version?.trim();
    final versionSuffix = normalizedVersion == null || normalizedVersion.isEmpty
        ? ''
        : '_$normalizedVersion';

    return 'users/$hashedAuthId/avatar$versionSuffix$extension';
  }

  static String _normalizedExtension({
    required String sourcePath,
    required String fallbackExtension,
  }) {
    final extension = path.extension(sourcePath).toLowerCase();
    return extension.isEmpty ? fallbackExtension : extension;
  }
}
