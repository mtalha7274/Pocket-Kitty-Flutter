import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoViewerScreen extends StatefulWidget {
  final VideoPlayerController controller;

  const VideoViewerScreen({
    super.key,
    required this.controller,
  });

  @override
  State<VideoViewerScreen> createState() => _VideoViewerScreenState();
}

class _VideoViewerScreenState extends State<VideoViewerScreen> {
  Timer? _progressTimer;
  double? _dragValueMs;
  bool _controlsVisible = false;
  bool _startedInitialPlayback = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChanged);
    _handleControllerChanged();
  }

  @override
  void dispose() {
    _stopProgressTimer();
    widget.controller.removeListener(_handleControllerChanged);
    super.dispose();
  }

  void _handleControllerChanged() {
    if (!mounted) return;

    final value = widget.controller.value;
    if (value.isInitialized && !_startedInitialPlayback) {
      _startedInitialPlayback = true;
      _playVideo(hideControls: true);
    }

    if (value.isPlaying) {
      _startProgressTimer();
    } else {
      _stopProgressTimer();

      final isNearEnd = value.duration > Duration.zero &&
          value.position >= value.duration - const Duration(milliseconds: 150);
      if (isNearEnd && !_controlsVisible) {
        setState(() {
          _controlsVisible = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: widget.controller,
          builder: (context, value, child) {
            final durationMs = value.duration.inMilliseconds;
            final sliderMax = durationMs <= 0 ? 1.0 : durationMs.toDouble();
            final rawPositionMs = _dragValueMs ??
                value.position.inMilliseconds
                    .clamp(0, durationMs <= 0 ? 0 : durationMs)
                    .toDouble();
            final sliderValue = rawPositionMs <= 150 ? 0.0 : rawPositionMs;
            final controlsShouldShow =
                !value.isPlaying || _controlsVisible || !value.isInitialized;

            return Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _handleVideoTap(value),
                    child: Center(
                      child: value.isInitialized
                          ? AspectRatio(
                              aspectRatio: value.aspectRatio <= 0
                                  ? 16 / 9
                                  : value.aspectRatio,
                              child: VideoPlayer(widget.controller),
                            )
                          : _buildLoadingPlaceholder(),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: !controlsShouldShow,
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: Tween<double>(
                                begin: 0.92,
                                end: 1,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: controlsShouldShow && value.isInitialized
                            ? GestureDetector(
                                key: ValueKey<bool>(value.isPlaying),
                                onTap: _togglePlayback,
                                child: Icon(
                                  value.isPlaying
                                      ? Icons.pause_circle_outline
                                      : Icons.play_circle_outline,
                                  color: Colors.white,
                                  size: 72,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 220),
                    offset:
                        controlsShouldShow ? Offset.zero : const Offset(0, 1),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 220),
                      opacity:
                          controlsShouldShow && value.isInitialized ? 1 : 0,
                      child: IgnorePointer(
                        ignoring: !controlsShouldShow || !value.isInitialized,
                        child: Container(
                          color: Colors.black.withAlpha(160),
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_formatDuration(Duration(milliseconds: sliderValue.round()))} / ${_formatDuration(value.duration)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 3,
                                  thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 6),
                                  overlayShape: const RoundSliderOverlayShape(
                                      overlayRadius: 14),
                                ),
                                child: Slider(
                                  value: sliderValue
                                      .clamp(0.0, sliderMax)
                                      .toDouble(),
                                  max: sliderMax,
                                  activeColor: Colors.white,
                                  inactiveColor: Colors.white24,
                                  onChangeStart: (value) {
                                    setState(() {
                                      _dragValueMs = value;
                                    });
                                  },
                                  onChanged: (value) {
                                    setState(() {
                                      _dragValueMs = value;
                                    });
                                  },
                                  onChangeEnd: (value) async {
                                    await widget.controller.seekTo(
                                      Duration(milliseconds: value.round()),
                                    );
                                    if (widget.controller.value.isPlaying) {
                                      _startProgressTimer();
                                    }
                                    if (!mounted) return;
                                    setState(() {
                                      _dragValueMs = null;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLoadingPlaceholder() {
    return Container(
      color: Colors.black,
      child: const Center(
        child: Icon(
          Icons.play_circle_outline,
          color: Colors.white,
          size: 72,
        ),
      ),
    );
  }

  void _handleVideoTap(VideoPlayerValue value) {
    if (!value.isInitialized) return;

    if (value.isPlaying && !_controlsVisible) {
      setState(() {
        _controlsVisible = true;
      });
      return;
    }

    _togglePlayback();
  }

  Future<void> _togglePlayback() async {
    if (!widget.controller.value.isInitialized) return;

    if (widget.controller.value.isPlaying) {
      await widget.controller.pause();
      if (!mounted) return;
      setState(() {
        _controlsVisible = true;
      });
      return;
    }

    await _playVideo(hideControls: true);
  }

  Future<void> _playVideo({required bool hideControls}) async {
    if (!widget.controller.value.isInitialized) return;

    final value = widget.controller.value;
    final isNearEnd = value.duration > Duration.zero &&
        value.position >= value.duration - const Duration(milliseconds: 150);
    if (isNearEnd) {
      await widget.controller.seekTo(Duration.zero);
    }

    await widget.controller.play();
    _startProgressTimer();

    if (!mounted) return;
    setState(() {
      _controlsVisible = !hideControls;
    });
  }

  void _startProgressTimer() {
    if (_progressTimer != null) return;

    _progressTimer = Timer.periodic(
      const Duration(milliseconds: 50),
      (_) {
        if (!mounted ||
            !widget.controller.value.isPlaying ||
            _dragValueMs != null) {
          _stopProgressTimer();
          return;
        }

        setState(() {});
      },
    );
  }

  void _stopProgressTimer() {
    _progressTimer?.cancel();
    _progressTimer = null;
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
