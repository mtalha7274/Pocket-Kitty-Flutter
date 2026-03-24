import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/resources/data_state.dart';
import '../data/repositories/remote/notifications/notification_repository.dart';
import '../models/notifications_models.dart';
import '../services/notification_polling_service.dart';

class NotificationsViewModel extends ChangeNotifier {
  final NotificationRepository _notificationRepository;
  final NotificationPollingService _notificationPollingService;

  List<NotificationData> _notifications = [];
  bool _isInitialLoading = false;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;

  int _badgeUnreadCount = 0;
  bool _hasWorkerFetchedNotifications = false;
  bool _isWorkerRunning = false;
  bool _isNotificationsScreenActive = false;
  bool _isDisposed = false;

  NotificationsViewModel(
    this._notificationRepository,
    this._notificationPollingService,
  );

  List<NotificationData> get notifications => _notifications;
  bool get isLoading => _isInitialLoading;
  bool get isRefreshing => _isRefreshing;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;

  int get badgeUnreadCount => _badgeUnreadCount;
  bool get hasUnreadBadge => _badgeUnreadCount > 0;
  String get unreadBadgeLabel =>
      _badgeUnreadCount > 10 ? '10+' : _badgeUnreadCount.toString();

  bool get hasWorkerFetchedNotifications => _hasWorkerFetchedNotifications;

  static const int _initialLimit = 30;
  static const int _loadMoreLimit = 20;
  static const int _loadMoreThreshold = 15;
  static const int _badgeLimit = 15;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> loadNotifications({bool refresh = false}) async {
    if (refresh) {
      await refreshNotifications();
      return;
    }
    await ensureLoadedForScreen();
  }

  Future<void> ensureLoadedForScreen() async {
    if (_isInitialLoading || _isRefreshing) return;

    // If worker has already fetched, the screen can render from cached state
    // (including empty state) without forcing skeleton loading.
    if (_hasWorkerFetchedNotifications) return;

    // If we already have data (e.g. preloaded before worker flag), no need to load.
    if (_notifications.isNotEmpty) return;

    await _loadInitialNotifications(showSkeleton: true);
  }

  Future<void> _loadInitialNotifications({required bool showSkeleton}) async {
    if (_isInitialLoading) return;

    if (showSkeleton) {
      _isInitialLoading = true;
      _errorMessage = null;
      _notifySafely();
    }

    final result = await _notificationRepository.getNotifications(
      limit: _initialLimit,
      cursorId: null,
    );

    if (result is DataSuccess) {
      _applyFreshNotifications(result.data ?? [], pageLimit: _initialLimit);
      _errorMessage = null;
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    if (showSkeleton) {
      _isInitialLoading = false;
      _notifySafely();
    }
  }

  Future<void> refreshNotifications() async {
    if (_isRefreshing || _isInitialLoading) return;

    _isRefreshing = true;
    _errorMessage = null;
    _notifySafely();

    final result = await _notificationRepository.getNotifications(
      limit: _initialLimit,
      cursorId: null,
    );

    if (result is DataSuccess) {
      _applyFreshNotifications(result.data ?? [], pageLimit: _initialLimit);
      _errorMessage = null;
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isRefreshing = false;
    _notifySafely();
  }

  Future<void> loadMoreIfNeeded(int currentIndex) async {
    final remaining = _notifications.length - currentIndex;
    if (remaining <= _loadMoreThreshold && _hasMore && !_isLoadingMore) {
      await loadMoreNotifications();
    }
  }

  Future<void> loadMoreNotifications() async {
    if (_isLoadingMore || _isInitialLoading || !_hasMore) return;

    final cursorId = _notifications.isNotEmpty ? _notifications.last.id : null;
    if (cursorId == null) return;

    _isLoadingMore = true;
    _notifySafely();

    final result = await _notificationRepository.getNotifications(
      limit: _loadMoreLimit,
      cursorId: cursorId,
    );

    if (result is DataSuccess) {
      final newNotifications = result.data ?? [];
      if (newNotifications.isNotEmpty) {
        final existingIds = _notifications.map((n) => n.id).toSet();
        _notifications.addAll(
          newNotifications.where((n) => !existingIds.contains(n.id)),
        );
      }
      _hasMore = newNotifications.length == _loadMoreLimit;
    }

    _isLoadingMore = false;
    _notifySafely();
  }

  Future<void> markAsRead(int notificationId) async {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index == -1) return;

    final old = _notifications[index];
    if (old.isRead) return;

    _notifications[index] = old.copyWith(isRead: true);
    _recalculateBadgeCount();
    _notifySafely();

    final result = await _notificationRepository.markAsRead(notificationId);
    if (result is DataFailed) {
      _notifications[index] = old;
      _recalculateBadgeCount();
      _notifySafely();
    }
  }

  Future<void> markAllAsRead() async {
    final unreadIndices = <int>[];
    final originals = <int, NotificationData>{};

    for (int i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        unreadIndices.add(i);
        originals[i] = _notifications[i];
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }

    if (unreadIndices.isEmpty) return;

    _recalculateBadgeCount();
    _notifySafely();

    final result = await _notificationRepository.markAllAsRead();
    if (result is DataFailed) {
      for (final entry in originals.entries) {
        _notifications[entry.key] = entry.value;
      }
      _recalculateBadgeCount();
      _notifySafely();
    }
  }

  Future<void> deleteNotification(int notificationId) async {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index == -1) return;

    final deletedNotification = _notifications[index];
    _notifications.removeAt(index);
    _recalculateBadgeCount();
    _notifySafely();

    final result = await _notificationRepository.deleteNotification(
      notificationId,
    );

    if (result is DataFailed) {
      _notifications.insert(index, deletedNotification);
      _recalculateBadgeCount();
      _notifySafely();
    }
  }

  Future<void> startUnreadBadgeWorker() async {
    if (_isWorkerRunning) return;

    _isWorkerRunning = true;
    _notificationPollingService.startPolling(
      limit: _badgeLimit,
      onNotificationsPolled: _handleWorkerNotifications,
    );
  }

  Future<void> fetchUnreadBadgeCount() async {
    if (_isNotificationsScreenActive) return;

    if (_isWorkerRunning) {
      await _notificationPollingService.pollNow();
      return;
    }

    await _notificationPollingService.fetchLatestOnce(
      limit: _badgeLimit,
      onNotificationsPolled: _handleWorkerNotifications,
    );
  }

  void setNotificationsScreenActive(bool isActive) {
    _isNotificationsScreenActive = isActive;

    if (!_isWorkerRunning) return;

    if (isActive) {
      // Pause background notification polling while the screen is managing the
      // notifications list directly.
      _notificationPollingService.pausePolling();
      return;
    }

    // Immediately resync once the screen is closed.
    _notificationPollingService.resumePolling();
    unawaited(_notificationPollingService.pollNow());
  }

  Future<void> _handleWorkerNotifications(
    List<NotificationData> latestNotifications,
  ) async {
    if (_isNotificationsScreenActive || _isDisposed) return;

    _hasWorkerFetchedNotifications = true;
    var didChange = false;
    final previousBadgeCount = _badgeUnreadCount;

    final merged = _mergeLatestWithCurrent(latestNotifications, _notifications);
    final shouldUpdateList = _notifications.isEmpty ||
        merged.length != _notifications.length ||
        !_sameIdsInOrder(merged, _notifications);

    if (shouldUpdateList) {
      _notifications = merged;
      if (_notifications.length <= _badgeLimit) {
        _hasMore = latestNotifications.length == _badgeLimit;
      }
      didChange = true;
    }

    _recalculateBadgeCount(from: latestNotifications);
    if (_badgeUnreadCount != previousBadgeCount) {
      didChange = true;
    }

    if (didChange) {
      _notifySafely();
    }
  }

  List<NotificationData> _mergeLatestWithCurrent(
    List<NotificationData> latest,
    List<NotificationData> current,
  ) {
    if (latest.isEmpty) return current;
    if (current.isEmpty) return latest;

    final merged = <NotificationData>[];
    final seenIds = <int>{};

    for (final notification in latest) {
      final id = notification.id;
      if (id == null || seenIds.add(id)) {
        merged.add(notification);
      }
    }

    for (final notification in current) {
      final id = notification.id;
      if (id == null || seenIds.add(id)) {
        merged.add(notification);
      }
    }

    return merged;
  }

  bool _sameIdsInOrder(
    List<NotificationData> first,
    List<NotificationData> second,
  ) {
    if (identical(first, second)) return true;
    if (first.length != second.length) return false;

    for (int i = 0; i < first.length; i++) {
      if (first[i].id != second[i].id) return false;
      if (first[i].isRead != second[i].isRead) return false;
    }

    return true;
  }

  void _applyFreshNotifications(
    List<NotificationData> freshNotifications, {
    required int pageLimit,
  }) {
    _notifications = freshNotifications;
    _hasMore = freshNotifications.length == pageLimit;
    _hasWorkerFetchedNotifications = true;
    _recalculateBadgeCount();
  }

  void _recalculateBadgeCount({List<NotificationData>? from}) {
    final source = from ?? _notifications.take(_badgeLimit).toList();
    _badgeUnreadCount = source.where((n) => !n.isRead).length;
  }

  void stopUnreadBadgeWorker() {
    _notificationPollingService.stopPolling();
    _isWorkerRunning = false;
  }

  void _notifySafely() {
    if (_isDisposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    stopUnreadBadgeWorker();
    super.dispose();
  }
}
