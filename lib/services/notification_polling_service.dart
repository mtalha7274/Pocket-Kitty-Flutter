import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/resources/data_state.dart';
import '../core/utils/helpers.dart';
import '../data/repositories/remote/notifications/notification_repository.dart';
import '../models/notifications_models.dart';

typedef OnNotificationsPolled = FutureOr<void> Function(
  List<NotificationData> notifications,
);

class NotificationPollingService with WidgetsBindingObserver {
  final NotificationRepository _notificationRepository;

  Timer? _pollingTimer;
  OnNotificationsPolled? _onNotificationsPolled;

  int _pollLimit = 15;
  bool _isDisposed = false;
  bool _isPolling = false;
  bool _isPaused = false;
  bool _isRequestInFlight = false;
  int _generation = 0;

  NotificationPollingService(this._notificationRepository) {
    WidgetsBinding.instance.addObserver(this);
  }

  void startPolling({
    required int limit,
    required OnNotificationsPolled onNotificationsPolled,
  }) {
    _generation++;
    _pollLimit = limit;
    _onNotificationsPolled = onNotificationsPolled;
    _isPolling = true;
    _isPaused = false;
    _restartTimer();
  }

  void pausePolling() {
    if (!_isPolling) return;

    _isPaused = true;
    _cancelPollingTimer();
  }

  void resumePolling() {
    if (!_isPolling) return;

    _isPaused = false;
    _restartTimer();
  }

  Future<void> pollNow() async {
    if (!_isPolling || _isPaused) return;

    await _pollLatest(_generation);
  }

  Future<void> fetchLatestOnce({
    required int limit,
    required OnNotificationsPolled onNotificationsPolled,
  }) async {
    if (_isDisposed || _isRequestInFlight) return;

    await _fetchLatest(
      limit: limit,
      onNotificationsPolled: onNotificationsPolled,
      generation: null,
    );
  }

  void stopPolling() {
    _generation++;
    _isPolling = false;
    _isPaused = false;
    _onNotificationsPolled = null;
    _cancelPollingTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isDisposed) return;

    if (state == AppLifecycleState.resumed) {
      _restartTimer();
      return;
    }

    _cancelPollingTimer();
  }

  void dispose() {
    if (_isDisposed) return;

    _isDisposed = true;
    stopPolling();
    WidgetsBinding.instance.removeObserver(this);
  }

  bool get _canRunTimers {
    if (_isDisposed) return false;

    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    return lifecycleState == null ||
        lifecycleState == AppLifecycleState.resumed;
  }

  void _restartTimer() {
    _cancelPollingTimer();

    if (!_isPolling || _isPaused || !_canRunTimers) {
      return;
    }

    unawaited(_pollLatest(_generation));
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => unawaited(_pollLatest(_generation)),
    );
  }

  Future<void> _pollLatest(int generation) async {
    if (_isDisposed ||
        !_isPolling ||
        _isPaused ||
        generation != _generation ||
        _isRequestInFlight) {
      return;
    }

    final callback = _onNotificationsPolled;
    if (callback == null) return;

    await _fetchLatest(
      limit: _pollLimit,
      onNotificationsPolled: callback,
      generation: generation,
    );
  }

  Future<void> _fetchLatest({
    required int limit,
    required OnNotificationsPolled onNotificationsPolled,
    required int? generation,
  }) async {
    _isRequestInFlight = true;
    try {
      final result = await _notificationRepository.getNotifications(
        limit: limit,
        cursorId: null,
      );

      if (_isDisposed || (generation != null && generation != _generation)) {
        return;
      }

      if (result is DataSuccess<List<NotificationData>>) {
        try {
          await Future.sync(
            () => onNotificationsPolled(
              result.data ?? const <NotificationData>[],
            ),
          );
        } catch (error, stackTrace) {
          printLog(
            '[NOTIFICATION POLLING] Callback failed: $error\n$stackTrace',
          );
        }
      } else if (result is DataFailed<List<NotificationData>>) {
        printLog(
          '[NOTIFICATION POLLING] Polling failed: ${result.error}',
        );
      }
    } catch (error, stackTrace) {
      printLog(
        '[NOTIFICATION POLLING] Polling crashed: $error\n$stackTrace',
      );
    } finally {
      _isRequestInFlight = false;
    }
  }

  void _cancelPollingTimer() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }
}
