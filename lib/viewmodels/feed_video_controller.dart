import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import '../core/constants/app_constants.dart';

class FeedVideoController extends ChangeNotifier {
  final Map<String, VideoPlayerController> _controllers = {};
  final Map<String, double> _visibilityMap = {};
  final Map<String, bool> _mutedStates = {};
  final List<String> _registrationOrder = [];
  String? _currentlyPlayingPostId;
  bool _isPaused = false;
  bool _evaluateScheduled = false;

  void registerController(String postId, VideoPlayerController controller) {
    if (_controllers.containsKey(postId)) {
      return;
    }

    _controllers[postId] = controller;
    _mutedStates.putIfAbsent(postId, () => true);

    if (!_registrationOrder.contains(postId)) {
      _registrationOrder.add(postId);
    }

    if (_currentlyPlayingPostId == postId) {
      _currentlyPlayingPostId = null;
      _schedulePlayPost(postId);
      return;
    }

    if (_isPaused) return;
    _scheduleEvaluateAndPlay();
  }

  void unregisterController(String postId) {
    final controller = _controllers.remove(postId);
    _visibilityMap.remove(postId);
    _mutedStates.remove(postId);
    _registrationOrder.remove(postId);

    if (controller != null) {
      unawaited(controller.pause());
    }

    if (_currentlyPlayingPostId == postId) {
      _currentlyPlayingPostId = null;
      if (_isPaused) {
        _notifyAfterFrame();
      } else {
        _scheduleEvaluateAndPlay();
      }
      return;
    }

    if (_isPaused) return;
    _scheduleEvaluateAndPlay();
  }

  void onVisibilityChanged(String postId, double visibleFraction) {
    _visibilityMap[postId] = visibleFraction;
    if (_isPaused) return;
    _scheduleEvaluateAndPlay();
  }

  void _scheduleEvaluateAndPlay() {
    if (_isPaused) return;
    if (_evaluateScheduled) return;
    _evaluateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _evaluateScheduled = false;
      if (_isPaused) return;
      _evaluateAndPlay();
    });
  }

  void _schedulePlayPost(String postId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isPaused) return;
      _playPost(postId);
    });
  }

  void pauseAll() {
    _isPaused = true;
    _currentlyPlayingPostId = null;
    _notifyAfterFrame();
    final controllers = List<VideoPlayerController>.from(_controllers.values);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isPaused) return;
      for (final controller in controllers) {
        unawaited(controller.pause());
      }
    });
  }

  void resumeEvaluation() {
    _isPaused = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isPaused) return;
      _evaluateAndPlay();
    });
  }

  VideoPlayerController? controllerFor(String postId) {
    return _controllers[postId];
  }

  Future<void> setMuted(String postId, bool isMuted) async {
    _mutedStates[postId] = isMuted;

    final controller = _controllers[postId];
    if (controller != null) {
      await controller.setVolume(isMuted ? 0 : 1);
    }
  }

  void _evaluateAndPlay() {
    if (_isPaused) return;

    final visibleCandidates = _registrationOrder.where((postId) {
      final visibleFraction = _visibilityMap[postId] ?? 0;
      return visibleFraction >= AppConstants.videoAutoplayVisibilityThreshold &&
          _controllers.containsKey(postId);
    }).toList();

    if (visibleCandidates.isEmpty) {
      final currentPostId = _currentlyPlayingPostId;
      if (currentPostId != null) {
        final currentController = _controllers[currentPostId];
        if (currentController != null) {
          unawaited(currentController.pause());
        }
        _currentlyPlayingPostId = null;
        notifyListeners();
      }
      return;
    }

    final targetPostId = visibleCandidates.first;
    for (final entry in _controllers.entries) {
      if (entry.key != targetPostId) {
        unawaited(entry.value.pause());
      }
    }
    _playPost(targetPostId);
  }

  void _playPost(String postId) {
    if (_currentlyPlayingPostId == postId) {
      return;
    }

    final previousPostId = _currentlyPlayingPostId;
    if (previousPostId != null) {
      final previousController = _controllers[previousPostId];
      if (previousController != null) {
        unawaited(previousController.pause());
      }
    }

    final controller = _controllers[postId];
    if (controller == null || !controller.value.isInitialized) {
      _currentlyPlayingPostId = null;
      notifyListeners();
      return;
    }

    _currentlyPlayingPostId = postId;
    unawaited(_startPlayback(postId, controller));
    notifyListeners();
  }

  Future<void> _startPlayback(
    String postId,
    VideoPlayerController controller,
  ) async {
    await controller.setVolume((_mutedStates[postId] ?? true) ? 0 : 1);
    await controller.setLooping(true);
    await controller.play();
  }

  void _notifyAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }
}
