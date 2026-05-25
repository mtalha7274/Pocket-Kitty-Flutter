import 'package:path/path.dart' as path;

import '../constants/app_constants.dart';

String resolveMediaUploadContentType({
  required String filePath,
  required String mediaType,
}) {
  final extension = path.extension(filePath).toLowerCase();

  if (mediaType == AppConstants.mediaTypeVideo) {
    switch (extension) {
      case '.mov':
        return 'video/quicktime';
      case '.m4v':
        return 'video/x-m4v';
      case '.3gp':
        return 'video/3gpp';
      case '.avi':
        return 'video/x-msvideo';
      case '.mkv':
        return 'video/x-matroska';
      case '.webm':
        return 'video/webm';
      default:
        return 'video/mp4';
    }
  }

  switch (extension) {
    case '.jpg':
    case '.jpeg':
      return 'image/jpeg';
    case '.png':
      return 'image/png';
    case '.heic':
      return 'image/heic';
    case '.heif':
      return 'image/heif';
    default:
      return 'image/webp';
  }
}
