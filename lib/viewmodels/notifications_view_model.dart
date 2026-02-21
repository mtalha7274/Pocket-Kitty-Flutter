import 'package:flutter/foundation.dart';
import '../core/resources/data_state.dart';
import '../data/repositories/remote/notifications/notification_repository.dart';
import '../models/notifications_models.dart';

class NotificationsViewModel extends ChangeNotifier {
  final NotificationRepository _notificationRepository;

  List<NotificationData> _notifications = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;

  NotificationsViewModel(this._notificationRepository);

  List<NotificationData> get notifications => _notifications;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;

  static const int _initialLimit = 30;
  static const int _loadMoreLimit = 20;
  static const int _loadMoreThreshold = 15;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> loadNotifications({bool refresh = false}) async {
    if (refresh) {
      _notifications.clear();
      _hasMore = true;
    }

    if (_isLoading || (!_hasMore && !refresh)) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final limit = refresh ? _initialLimit : _loadMoreLimit;
    final lastCreatedAt = refresh
        ? null
        : _notifications.isNotEmpty
            ? _notifications.last.createdAt
            : null;

    final result = await _notificationRepository.getNotifications(
      limit: limit,
      lastCreatedAt: lastCreatedAt,
    );

    if (result is DataSuccess) {
      final newNotifications = result.data ?? [];
      if (refresh) {
        _notifications = newNotifications;
      } else {
        _notifications.addAll(newNotifications);
      }
      _hasMore = newNotifications.length == limit;
    } else if (result is DataFailed) {
      _errorMessage = result.error;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadMoreIfNeeded(int currentIndex) async {
    final remaining = _notifications.length - currentIndex;
    if (remaining <= _loadMoreThreshold && _hasMore && !_isLoadingMore) {
      _isLoadingMore = true;
      notifyListeners();

      final lastCreatedAt =
          _notifications.isNotEmpty ? _notifications.last.createdAt : null;

      final result = await _notificationRepository.getNotifications(
        limit: _loadMoreLimit,
        lastCreatedAt: lastCreatedAt,
      );

      if (result is DataSuccess) {
        final newNotifications = result.data ?? [];
        _notifications.addAll(newNotifications);
        _hasMore = newNotifications.length == _loadMoreLimit;
      }

      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> markAsRead(int notificationId) async {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index == -1) return;

    final old = _notifications[index];
    if (old.isRead) return;

    _notifications[index] = old.copyWith(isRead: true);
    notifyListeners();

    final result = await _notificationRepository.markAsRead(notificationId);
    if (result is DataFailed) {
      _notifications[index] = old;
      notifyListeners();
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
    notifyListeners();

    final result = await _notificationRepository.markAllAsRead();
    if (result is DataFailed) {
      for (final entry in originals.entries) {
        _notifications[entry.key] = entry.value;
      }
      notifyListeners();
    }
  }
}
