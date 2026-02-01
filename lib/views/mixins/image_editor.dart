import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pet_assistant/core/utils/helpers.dart';
import 'package:path/path.dart' as path;

mixin ImageEditorMixin {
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
}
