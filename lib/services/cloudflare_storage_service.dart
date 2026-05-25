import 'dart:io';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Headers;

import '../config/app_config.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/view_constants.dart';
import '../core/services/auth_session_store.dart';
import '../core/resources/custom_exceptions.dart';
import '../models/storage_upload_models.dart';

class CloudflareStorageService {
  CloudflareStorageService({
    Dio? dio,
    FirebaseFunctions? functions,
    AuthSessionStore? authSessionStore,
    SupabaseClient? supabaseClient,
  })  : _dio = dio ?? Dio(),
        _functions = functions ?? FirebaseFunctions.instance,
        _authSessionStore = authSessionStore ?? AuthSessionStore(),
        _supabaseClient = supabaseClient ?? Supabase.instance.client;

  final Dio _dio;
  final FirebaseFunctions _functions;
  final AuthSessionStore _authSessionStore;
  final SupabaseClient _supabaseClient;

  Future<String> uploadFile({
    required String bucket,
    required String filePath,
    required File file,
    required String contentType,
    bool upsert = false,
    PreparedStorageUpload? preparedUpload,
  }) async {
    final normalizedPath = _normalizeRelativePath(filePath);
    if (normalizedPath.isEmpty) {
      throw _storageException('Missing storage path for upload.');
    }

    final fileLength = await file.length();
    final uploadPayload = _canUsePreparedUpload(
            preparedUpload, bucket, normalizedPath, contentType, upsert)
        ? preparedUpload!
        : await prepareUpload(
            bucket: bucket,
            filePath: normalizedPath,
            contentType: contentType,
            upsert: upsert,
          );

    final response = await _dio.putUri(
      Uri.parse(uploadPayload.uploadUrl),
      data: file.openRead(),
      options: Options(
        headers: {
          ...uploadPayload.headers,
          Headers.contentLengthHeader: fileLength,
          if (contentType.isNotEmpty) Headers.contentTypeHeader: contentType,
        },
        responseType: ResponseType.plain,
        validateStatus: (_) => true,
      ),
    );

    _throwIfRequestFailed(
      response: response,
      method: 'PUT',
      logicalBucket: bucket,
      objectPath: normalizedPath,
    );

    return uploadPayload.filePath;
  }

  Future<PreparedStorageUpload> prepareUpload({
    required String bucket,
    required String filePath,
    required String contentType,
    bool upsert = false,
  }) async {
    final normalizedPath = _normalizeRelativePath(filePath);
    if (normalizedPath.isEmpty) {
      throw _storageException('Missing storage path for upload.');
    }

    try {
      final result = await _callStorageFunction(AppConfig.createR2UploadUrl, {
        'bucket': bucket,
        'contentType': contentType,
        'filePath': normalizedPath,
        'upsert': upsert,
      });

      final payload = _coerceMap(result.data);
      return PreparedStorageUpload(
        bucket: bucket,
        filePath: _readRequiredString(
          payload,
          'filePath',
          errorContext:
              'Missing file path from ${AppConfig.createR2UploadUrl}.',
        ),
        headers: _coerceHeaders(payload['headers']),
        uploadUrl: _readRequiredString(
          payload,
          'uploadUrl',
          errorContext:
              'Missing upload URL from ${AppConfig.createR2UploadUrl}.',
        ),
        contentType: contentType,
        upsert: upsert,
      );
    } on FirebaseFunctionsException catch (error, stackTrace) {
      throw _storageException(
        error.message ?? 'Failed to prepare Cloudflare upload.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> deleteFile({
    required String bucket,
    required String filePath,
  }) async {
    final extractedPath = extractRelativePathFromUrl(filePath, bucket: bucket);
    final normalizedPath = extractedPath ?? _normalizeRelativePath(filePath);

    if (isRemoteUrl(filePath) && extractedPath == null) {
      throw _storageException('Unable to resolve relative storage path.');
    }

    if (normalizedPath.isEmpty) {
      throw _storageException('Missing storage path for delete.');
    }

    try {
      await _callStorageFunction(AppConfig.deleteR2Object, {
        'bucket': bucket,
        'filePath': normalizedPath,
      });
    } on FirebaseFunctionsException catch (error, stackTrace) {
      throw _storageException(
        error.message ?? 'Failed to delete file from Cloudflare storage.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  static String buildPublicUrl({
    required String bucket,
    required String relativePath,
    bool? debugOverride,
  }) {
    final trimmedPath = relativePath.trim();
    if (isRemoteUrl(trimmedPath)) {
      return trimmedPath;
    }

    final publicBaseUrl = AppConfig.resolveCloudflarePublicUrl(
      bucket,
      debugOverride: debugOverride,
    );

    if (publicBaseUrl == null || publicBaseUrl.trim().isEmpty) {
      throw CustomException(
        type: CustomExceptionType.restfulRequest,
        message: ViewConstants.somethingWentWrong.tr(),
        error: 'Missing Cloudflare public URL for bucket $bucket.',
      );
    }

    final normalizedBase = _normalizeBaseUrl(publicBaseUrl);
    final normalizedPath = _normalizeRelativePath(trimmedPath);
    return normalizedPath.isEmpty
        ? normalizedBase
        : '$normalizedBase/$normalizedPath';
  }

  static bool isRemoteUrl(String value) {
    final trimmed = value.trim();
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
  }

  static String? extractRelativePathFromUrl(
    String value, {
    String? bucket,
  }) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    if (!isRemoteUrl(trimmed)) {
      return _normalizeRelativePath(trimmed);
    }

    final logicalBuckets = bucket == null
        ? const [
            AppConstants.chatStorageBucket,
            AppConstants.communityStorageBucket,
          ]
        : <String>[bucket];

    final uri = Uri.tryParse(trimmed);
    if (uri == null) {
      return null;
    }

    for (final logicalBucket in logicalBuckets) {
      final cloudflarePath = _extractFromCloudflareUrl(
        uri: uri,
        logicalBucket: logicalBucket,
      );
      if (cloudflarePath != null) {
        return cloudflarePath;
      }

      final supabasePath = _extractFromSupabaseUrl(
        uri: uri,
        logicalBucket: logicalBucket,
      );
      if (supabasePath != null) {
        return supabasePath;
      }
    }

    return null;
  }

  static String resolveLogicalBucketFromReference(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return AppConstants.communityStorageBucket;
    }

    if (!isRemoteUrl(trimmed)) {
      final normalized = _normalizeRelativePath(trimmed);
      if (RegExp(r'^\d+/').hasMatch(normalized) ||
          normalized.startsWith('${AppConstants.chatStorageBucket}/') ||
          normalized.startsWith('chats/')) {
        return AppConstants.chatStorageBucket;
      }
      return AppConstants.communityStorageBucket;
    }

    for (final bucket in const [
      AppConstants.chatStorageBucket,
      AppConstants.communityStorageBucket,
    ]) {
      if (extractRelativePathFromUrl(trimmed, bucket: bucket) != null) {
        return bucket;
      }
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null) {
      return AppConstants.communityStorageBucket;
    }

    for (final bucket in const [
      AppConstants.chatStorageBucket,
      AppConstants.communityStorageBucket,
    ]) {
      if (_extractFromCloudflareUrl(uri: uri, logicalBucket: bucket) != null ||
          _extractFromSupabaseUrl(uri: uri, logicalBucket: bucket) != null) {
        return bucket;
      }
    }

    return AppConstants.communityStorageBucket;
  }

  Future<HttpsCallableResult<dynamic>> _callStorageFunction(
    String functionName,
    Map<String, dynamic> payload,
  ) async {
    final callable = _functions.httpsCallable(functionName);

    try {
      return await callable.call({
        ...payload,
        'supabaseAccessToken': await _requireSupabaseAccessToken(),
      });
    } on FirebaseFunctionsException catch (error) {
      if (error.code != 'unauthenticated') {
        rethrow;
      }

      return callable.call({
        ...payload,
        'supabaseAccessToken': await _requireSupabaseAccessToken(
          forceRefresh: true,
        ),
      });
    }
  }

  Future<String> _requireSupabaseAccessToken({
    bool forceRefresh = false,
  }) async {
    var session =
        _authSessionStore.session ?? _supabaseClient.auth.currentSession;
    if (session == null) {
      throw _storageException('Missing active Supabase session.');
    }

    if (forceRefresh || session.isExpired) {
      try {
        final refreshedAuth = await _supabaseClient.auth.refreshSession();
        session = refreshedAuth.session ?? _supabaseClient.auth.currentSession;
        _authSessionStore.updateSession(session);
      } catch (error, stackTrace) {
        throw _storageException(
          'Failed to refresh Supabase session.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }

    final accessToken = session?.accessToken.trim();
    if (accessToken == null || accessToken.isEmpty) {
      throw _storageException('Missing active Supabase session.');
    }

    return accessToken;
  }

  CustomException _storageException(
    String errorMessage, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    return CustomException(
      type: CustomExceptionType.restfulRequest,
      message: ViewConstants.somethingWentWrong.tr(),
      error: error ?? errorMessage,
      stackTrace: stackTrace,
    );
  }

  void _throwIfRequestFailed({
    required Response<dynamic> response,
    required String method,
    required String logicalBucket,
    required String objectPath,
  }) {
    final statusCode = response.statusCode ?? 0;
    if (statusCode >= 200 && statusCode < 300) {
      return;
    }

    throw CustomException(
      type: CustomExceptionType.restfulRequest,
      message: ViewConstants.somethingWentWrong.tr(),
      statusCode: statusCode,
      error: '$method $logicalBucket/$objectPath failed with $statusCode.',
      response: response.data,
    );
  }

  Map<String, dynamic> _coerceMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    throw CustomException(
      type: CustomExceptionType.invalidServerResponse,
      message: ViewConstants.somethingWentWrong.tr(),
      error: 'Unexpected callable response payload: $value',
    );
  }

  Map<String, String> _coerceHeaders(dynamic value) {
    if (value == null) {
      return const {};
    }

    if (value is! Map) {
      throw CustomException(
        type: CustomExceptionType.invalidServerResponse,
        message: ViewConstants.somethingWentWrong.tr(),
        error: 'Unexpected storage headers payload: $value',
      );
    }

    return value.map(
      (key, headerValue) => MapEntry(
        key.toString(),
        headerValue.toString(),
      ),
    );
  }

  String _readRequiredString(
    Map<String, dynamic> payload,
    String key, {
    required String errorContext,
  }) {
    final value = payload[key]?.toString().trim();
    if (value == null || value.isEmpty) {
      throw CustomException(
        type: CustomExceptionType.invalidServerResponse,
        message: ViewConstants.somethingWentWrong.tr(),
        error: errorContext,
      );
    }

    return value;
  }

  static String _normalizeBaseUrl(String value) {
    return value.trim().replaceFirst(RegExp(r'/+$'), '');
  }

  static String _normalizeRelativePath(String value) {
    return value.trim().replaceFirst(RegExp(r'^/+'), '');
  }

  static List<String> _knownBucketNamesForLogicalBucket(String logicalBucket) {
    return <String>{
      logicalBucket,
      AppConfig.resolveStorageBucketName(
        logicalBucket,
        debugOverride: false,
      ),
      AppConfig.resolveStorageBucketName(
        logicalBucket,
        debugOverride: true,
      ),
    }.toList(growable: false);
  }

  static String? _extractFromCloudflareUrl({
    required Uri uri,
    required String logicalBucket,
  }) {
    for (final debugFlag in [false, true]) {
      final publicUrl = AppConfig.resolveCloudflarePublicUrl(
        logicalBucket,
        debugOverride: debugFlag,
      );
      if (publicUrl != null && publicUrl.trim().isNotEmpty) {
        final result = _extractRelativeFromBase(uri: uri, baseUrl: publicUrl);
        if (result != null) return result;
      }
    }

    return null;
  }

  static String? _extractRelativeFromBase({
    required Uri uri,
    required String baseUrl,
  }) {
    final baseUri = Uri.tryParse(baseUrl.trim());
    if (baseUri == null || uri.host != baseUri.host) return null;

    final baseSegments =
        baseUri.pathSegments.where((s) => s.isNotEmpty).toList(growable: false);
    final pathSegments = uri.pathSegments;

    if (pathSegments.length <= baseSegments.length) return null;

    for (var i = 0; i < baseSegments.length; i++) {
      if (pathSegments[i] != baseSegments[i]) return null;
    }

    return pathSegments.skip(baseSegments.length).join('/');
  }

  static String? _extractFromSupabaseUrl({
    required Uri uri,
    required String logicalBucket,
  }) {
    const markerSegments = ['storage', 'v1', 'object', 'public'];
    final markerIndex = _indexOfSublist(uri.pathSegments, markerSegments);
    if (markerIndex == -1) {
      return null;
    }

    final bucketIndex = markerIndex + markerSegments.length;
    if (bucketIndex >= uri.pathSegments.length - 1) {
      return null;
    }

    final bucketSegment = uri.pathSegments[bucketIndex];
    if (!_knownBucketNamesForLogicalBucket(logicalBucket)
        .contains(bucketSegment)) {
      return null;
    }

    return uri.pathSegments.skip(bucketIndex + 1).join('/');
  }

  static int _indexOfSublist(List<String> haystack, List<String> needle) {
    if (needle.isEmpty || haystack.length < needle.length) {
      return -1;
    }

    for (var start = 0; start <= haystack.length - needle.length; start++) {
      var matches = true;
      for (var offset = 0; offset < needle.length; offset++) {
        if (haystack[start + offset] != needle[offset]) {
          matches = false;
          break;
        }
      }
      if (matches) {
        return start;
      }
    }

    return -1;
  }

  bool _canUsePreparedUpload(
    PreparedStorageUpload? preparedUpload,
    String bucket,
    String normalizedPath,
    String contentType,
    bool upsert,
  ) {
    if (preparedUpload == null) {
      return false;
    }

    return preparedUpload.bucket == bucket &&
        _normalizeRelativePath(preparedUpload.filePath) == normalizedPath &&
        preparedUpload.contentType == contentType &&
        preparedUpload.upsert == upsert;
  }
}
