import 'dart:async';

import 'package:flutter/material.dart';

mixin SearchDebounceMixin<T extends StatefulWidget> on State<T> {
  Timer? _searchDebounceTimer;

  static const Duration searchDebounceDuration =
      Duration(milliseconds: 300);

  void disposeSearchDebounce() {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = null;
  }

  void cancelSearchDebounce() {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = null;
  }

  void scheduleSearchDebounce(
    VoidCallback action, {
    Duration duration = searchDebounceDuration,
  }) {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(duration, () {
      if (!mounted) return;
      action();
    });
  }
}
