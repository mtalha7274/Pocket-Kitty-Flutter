import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';

class StorageRepository {
  final SupabaseClient _supabase;

  StorageRepository(this._supabase);

  Future<DataState<String>> uploadFile({
    required String bucket,
    required String filePath,
    required File file,
    required String contentType,
    bool upsert = false,
  }) async {
    return await ErrorHandler.onNetworkRequest<String>(
      fetch: () async {
        await _supabase.storage.from(bucket).uploadBinary(
              filePath,
              await file.readAsBytes(),
              fileOptions: FileOptions(
                contentType: contentType,
                upsert: upsert,
              ),
            );

        return filePath;
      },
    );
  }

  Future<DataState<List<String>>> uploadFiles({
    required String bucket,
    required List<String> filePaths,
    required List<File> files,
    required String contentType,
    bool upsert = false,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<String>>(
      fetch: () async {
        final uploadFutures = <Future<String>>[];

        for (int i = 0; i < files.length; i++) {
          final file = files[i];
          final filePath = filePaths[i];

          uploadFutures.add(
            _supabase.storage
                .from(bucket)
                .uploadBinary(
                  filePath,
                  await file.readAsBytes(),
                  fileOptions: FileOptions(
                    contentType: contentType,
                    upsert: upsert,
                  ),
                )
                .then((_) => filePath),
          );
        }

        final uploadedPaths = await Future.wait(uploadFutures);
        return uploadedPaths;
      },
    );
  }

  Future<DataState<String>> uploadImage({
    required String bucket,
    required String filePath,
    required File file,
    String? contentType,
    bool upsert = false,
  }) async {
    return uploadFile(
      bucket: bucket,
      filePath: filePath,
      file: file,
      contentType: contentType ?? 'image/webp',
      upsert: upsert,
    );
  }

  Future<DataState<List<String>>> uploadImages({
    required String bucket,
    required List<String> filePaths,
    required List<File> files,
    String? contentType,
    bool upsert = false,
  }) async {
    return uploadFiles(
      bucket: bucket,
      filePaths: filePaths,
      files: files,
      contentType: contentType ?? 'image/webp',
      upsert: upsert,
    );
  }

  Future<DataState<void>> deleteImage({
    required String bucket,
    required String filePath,
  }) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase.storage.from(bucket).remove([filePath]);
      },
    );
  }

  Future<DataState<void>> deleteImages({
    required String bucket,
    required List<String> filePaths,
  }) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase.storage.from(bucket).remove(filePaths);
      },
    );
  }
}
