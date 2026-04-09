import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/view_constants.dart';
import '../utils/helpers.dart';
import 'custom_exceptions.dart';
import 'data_state.dart';

class ErrorHandler {
  static String get defaultCatchPhrase => ViewConstants.somethingWentWrong.tr();

  static String resolveErrorMessage(String? errorMessage) {
    final trimmedMessage = errorMessage?.trim();
    if (trimmedMessage == null || trimmedMessage.isEmpty) {
      return defaultCatchPhrase;
    }

    final translatedMessage = trimmedMessage.tr();
    if (_isUnclearErrorMessage(trimmedMessage) ||
        _isUnclearErrorMessage(translatedMessage)) {
      return defaultCatchPhrase;
    }

    return translatedMessage;
  }

  static Future<DataState<T>> onNetworkRequest<T>({
    required Future<dynamic> Function() fetch,
    Duration? timeout = const Duration(seconds: 60),
  }) async {
    try {
      final future = fetch();
      final response = (timeout == null
              ? await future
              : await future.timeout(
                  timeout,
                  onTimeout: () =>
                      throw TimeoutException(ViewConstants.requestTimeout),
                ))
          as T;
      return DataSuccess<T>(response);
    } on TimeoutException catch (e, s) {
      final errorMessage = resolveErrorMessage(e.message);
      _showErrorInConsole(error: errorMessage, stackTrace: s);
      return DataFailed(errorMessage);
    } on CustomException catch (e, s) {
      final errorMessage = resolveErrorMessage(e.message);
      final errorToLog = e.error ?? e.message;
      _showErrorInConsole(error: errorToLog, stackTrace: e.stackTrace ?? s);
      return DataFailed(errorMessage);
    } on PostgrestException catch (e, s) {
      _showErrorInConsole(
        error: 'PostgrestException: ${e.message}'
            '\nCode: ${e.code}'
            '\nDetails: ${e.details}'
            '\nHint: ${e.hint}',
        stackTrace: s,
      );
      return DataFailed(defaultCatchPhrase);
    } on StorageException catch (e, s) {
      _showErrorInConsole(
        error: 'StorageException: ${e.message}'
            '\nError: ${e.error}'
            '\nStatusCode: ${e.statusCode}',
        stackTrace: s,
      );
      return DataFailed(defaultCatchPhrase);
    } catch (e, s) {
      final rawError = e.toString();
      final errorMessage = resolveErrorMessage(rawError);
      _showErrorInConsole(error: rawError, stackTrace: s);
      return DataFailed(errorMessage);
    }
  }

  static bool _isUnclearErrorMessage(String errorMessage) {
    return errorMessage.startsWith('{') ||
        errorMessage.startsWith('[') ||
        errorMessage.contains('FormatException') ||
        errorMessage.contains("type '") ||
        errorMessage.contains('Exception:') ||
        errorMessage.startsWith('Instance of ') ||
        errorMessage.startsWith('Unhandled exception');
  }

  static void _showErrorInConsole<T>({
    error,
    stackTrace,
  }) {
    printLog('$error\n$stackTrace');
  }
}
