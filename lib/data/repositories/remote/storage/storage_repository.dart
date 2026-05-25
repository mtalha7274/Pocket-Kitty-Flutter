import 'dart:io';

import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../models/storage_upload_models.dart';
import '../../../../services/cloudflare_storage_service.dart';

class StorageRepository {
  final CloudflareStorageService _cloudflareStorageService;

  StorageRepository(this._cloudflareStorageService);

  Future<DataState<String>> uploadFile({
    required String bucket,
    required String filePath,
    required File file,
    required String contentType,
    bool upsert = false,
    PreparedStorageUpload? preparedUpload,
  }) async {
    return await ErrorHandler.onNetworkRequest<String>(
      fetch: () async {
        return _cloudflareStorageService.uploadFile(
          bucket: bucket,
          filePath: filePath,
          file: file,
          contentType: contentType,
          upsert: upsert,
          preparedUpload: preparedUpload,
        );
      },
    );
  }

  Future<DataState<PreparedStorageUpload>> prepareUpload({
    required String bucket,
    required String filePath,
    required String contentType,
    bool upsert = false,
  }) async {
    return await ErrorHandler.onNetworkRequest<PreparedStorageUpload>(
      fetch: () async {
        return _cloudflareStorageService.prepareUpload(
          bucket: bucket,
          filePath: filePath,
          contentType: contentType,
          upsert: upsert,
        );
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
            _cloudflareStorageService.uploadFile(
              bucket: bucket,
              filePath: filePath,
              file: file,
              contentType: contentType,
              upsert: upsert,
            ),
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
        await _cloudflareStorageService.deleteFile(
          bucket: bucket,
          filePath: filePath,
        );
      },
    );
  }

  Future<DataState<void>> deleteImages({
    required String bucket,
    required List<String> filePaths,
  }) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await Future.wait(
          filePaths.map(
            (filePath) => _cloudflareStorageService.deleteFile(
              bucket: bucket,
              filePath: filePath,
            ),
          ),
        );
      },
    );
  }
}
