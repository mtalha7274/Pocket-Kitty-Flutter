import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../config/app_config.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/view_constants.dart';
import '../core/resources/custom_exceptions.dart';

class CloudflareStorageService {
  CloudflareStorageService({Dio? dio}) : _dio = dio ?? Dio();

  static const String _awsAlgorithm = 'AWS4-HMAC-SHA256';
  static const String _awsRegion = 'auto';
  static const String _awsService = 's3';

  final Dio _dio;

  Future<String> uploadFile({
    required String bucket,
    required String filePath,
    required File file,
    required String contentType,
    bool upsert = false,
  }) async {
    final normalizedPath = _normalizeRelativePath(filePath);
    final fileLength = await file.length();
    final request = _buildSignedRequest(
      logicalBucket: bucket,
      objectPath: normalizedPath,
      method: 'PUT',
      contentType: contentType,
      payloadHash: 'UNSIGNED-PAYLOAD',
    );

    final response = await _dio.putUri(
      request.uri,
      data: file.openRead(),
      options: Options(
        headers: {
          ...request.headers,
          Headers.contentLengthHeader: fileLength,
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

    return normalizedPath;
  }

  Future<void> deleteFile({
    required String bucket,
    required String filePath,
  }) async {
    final normalizedPath = _normalizeRelativePath(filePath);
    final request = _buildSignedRequest(
      logicalBucket: bucket,
      objectPath: normalizedPath,
      method: 'DELETE',
    );

    final response = await _dio.deleteUri(
      request.uri,
      options: Options(
        headers: request.headers,
        responseType: ResponseType.plain,
        validateStatus: (_) => true,
      ),
    );

    _throwIfRequestFailed(
      response: response,
      method: 'DELETE',
      logicalBucket: bucket,
      objectPath: normalizedPath,
    );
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

  _SignedRequest _buildSignedRequest({
    required String logicalBucket,
    required String objectPath,
    required String method,
    String? contentType,
    String? payloadHash,
  }) {
    final apiBaseUrl = AppConfig.cloudflareS3Api;
    final accessKeyId = AppConfig.resolveCloudflareAccessKeyId(logicalBucket);
    final secretAccessKey =
        AppConfig.resolveCloudflareSecretAccessKey(logicalBucket);

    if (apiBaseUrl == null ||
        accessKeyId == null ||
        secretAccessKey == null ||
        accessKeyId.isEmpty ||
        secretAccessKey.isEmpty) {
      throw CustomException(
        type: CustomExceptionType.restfulRequest,
        message: ViewConstants.somethingWentWrong.tr(),
        error: 'Missing Cloudflare R2 configuration for bucket $logicalBucket.',
      );
    }

    final actualBucketName = AppConfig.resolveStorageBucketName(logicalBucket);
    final baseUri = Uri.parse(apiBaseUrl);
    final now = DateTime.now().toUtc();
    final amzDate = _formatAmzDate(now);
    final dateStamp = _formatDateStamp(now);
    final requestPath = _buildRequestPath(
      baseUri: baseUri,
      bucketName: actualBucketName,
      objectPath: objectPath,
    );
    final requestUri = baseUri.replace(
      path: requestPath,
      query: null,
      fragment: null,
    );

    final effectivePayloadHash =
        payloadHash ?? sha256.convert(Uint8List(0)).toString();
    final canonicalHeaders = <String, String>{
      'host': _hostHeaderValue(requestUri),
      'x-amz-content-sha256': effectivePayloadHash,
      'x-amz-date': amzDate,
      if (contentType != null && contentType.isNotEmpty)
        'content-type': contentType,
    };
    final signedHeaders = canonicalHeaders.keys.toList()..sort();
    final canonicalRequest = [
      method,
      requestPath,
      '',
      signedHeaders
          .map((header) => '$header:${canonicalHeaders[header]!.trim()}\n')
          .join(),
      signedHeaders.join(';'),
      effectivePayloadHash,
    ].join('\n');

    final credentialScope = '$dateStamp/$_awsRegion/$_awsService/aws4_request';
    final stringToSign = [
      _awsAlgorithm,
      amzDate,
      credentialScope,
      sha256.convert(utf8.encode(canonicalRequest)).toString(),
    ].join('\n');

    final signingKey = _buildSigningKey(
      secretAccessKey: secretAccessKey,
      dateStamp: dateStamp,
    );
    final signature = Hmac(
      sha256,
      signingKey,
    ).convert(utf8.encode(stringToSign)).toString();

    final headers = <String, String>{
      ...canonicalHeaders,
      'authorization':
          '$_awsAlgorithm Credential=$accessKeyId/$credentialScope, '
              'SignedHeaders=${signedHeaders.join(';')}, Signature=$signature',
    };

    return _SignedRequest(
      uri: requestUri,
      headers: headers,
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

  static List<int> _buildSigningKey({
    required String secretAccessKey,
    required String dateStamp,
  }) {
    final dateKey = Hmac(
      sha256,
      utf8.encode('AWS4$secretAccessKey'),
    ).convert(utf8.encode(dateStamp)).bytes;
    final dateRegionKey = Hmac(
      sha256,
      dateKey,
    ).convert(utf8.encode(_awsRegion)).bytes;
    final dateRegionServiceKey = Hmac(
      sha256,
      dateRegionKey,
    ).convert(utf8.encode(_awsService)).bytes;
    return Hmac(
      sha256,
      dateRegionServiceKey,
    ).convert(utf8.encode('aws4_request')).bytes;
  }

  static String _buildRequestPath({
    required Uri baseUri,
    required String bucketName,
    required String objectPath,
  }) {
    final segments = <String>[
      ...baseUri.pathSegments.where((segment) => segment.isNotEmpty),
      bucketName,
      ..._normalizeRelativePath(objectPath)
          .split('/')
          .where((segment) => segment.isNotEmpty),
    ];

    if (segments.isEmpty) {
      return '/';
    }

    return '/${segments.map(_encodePathSegment).join('/')}';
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

    final apiBaseUrl = AppConfig.cloudflareS3Api;
    if (apiBaseUrl == null || apiBaseUrl.trim().isEmpty) return null;

    final apiUri = Uri.tryParse(apiBaseUrl.trim());
    if (apiUri == null || uri.host != apiUri.host) return null;

    final prefixSegments = apiUri.pathSegments
        .where((segment) => segment.isNotEmpty)
        .toList(growable: false);
    final pathSegments = uri.pathSegments;
    if (pathSegments.length <= prefixSegments.length) return null;

    for (var index = 0; index < prefixSegments.length; index++) {
      if (pathSegments[index] != prefixSegments[index]) return null;
    }

    final bucketIndex = prefixSegments.length;
    final bucketSegment = pathSegments[bucketIndex];
    if (!_knownBucketNamesForLogicalBucket(logicalBucket)
            .contains(bucketSegment) ||
        pathSegments.length <= bucketIndex + 1) {
      return null;
    }

    return pathSegments.skip(bucketIndex + 1).join('/');
  }

  static String? _extractRelativeFromBase({
    required Uri uri,
    required String baseUrl,
  }) {
    final baseUri = Uri.tryParse(baseUrl.trim());
    if (baseUri == null || uri.host != baseUri.host) return null;

    final baseSegments = baseUri.pathSegments
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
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
    if (!_knownBucketNamesForLogicalBucket(logicalBucket).contains(bucketSegment)) {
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

  static String _encodePathSegment(String value) {
    return Uri.encodeComponent(value)
        .replaceAll('+', '%20')
        .replaceAll('%7E', '~');
  }

  static String _hostHeaderValue(Uri uri) {
    final hasExplicitPort = uri.hasPort && uri.port != 80 && uri.port != 443;
    return hasExplicitPort ? '${uri.host}:${uri.port}' : uri.host;
  }

  static String _formatAmzDate(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    final second = value.second.toString().padLeft(2, '0');
    return '$year$month${day}T$hour$minute${second}Z';
  }

  static String _formatDateStamp(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '$year$month$day';
  }
}

class _SignedRequest {
  const _SignedRequest({
    required this.uri,
    required this.headers,
  });

  final Uri uri;
  final Map<String, String> headers;
}
