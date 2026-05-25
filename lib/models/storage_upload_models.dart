import '../core/resources/data_state.dart';

class PreparedStorageUpload {
  const PreparedStorageUpload({
    required this.bucket,
    required this.filePath,
    required this.uploadUrl,
    required this.headers,
    required this.contentType,
    this.upsert = false,
  });

  final String bucket;
  final String filePath;
  final String uploadUrl;
  final Map<String, String> headers;
  final String contentType;
  final bool upsert;
}

class PreparedStorageUploadSlot {
  const PreparedStorageUploadSlot({
    required this.filePath,
    required this.contentType,
    required this.reservationFuture,
  });

  final String filePath;
  final String contentType;
  final Future<DataState<PreparedStorageUpload>> reservationFuture;
}
