import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:video_player/video_player.dart';

import '../../config/router/app_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/extensions/double.dart';
import '../../core/extensions/int.dart';
import '../../widgets/supabase_image.dart';

class VideoViewerScreen extends StatefulWidget {
  final VideoPlayerController controller;
  final bool ownsController;
  final String? thumbnailUrl;
  final int? thumbnailWidth;
  final int? thumbnailHeight;

  const VideoViewerScreen({
    super.key,
    required this.controller,
    required this.ownsController,
    this.thumbnailUrl,
    this.thumbnailWidth,
    this.thumbnailHeight,
  });

  @override
  State<VideoViewerScreen> createState() => _VideoViewerScreenState();
}

class _VideoViewerScreenState extends State<VideoViewerScreen> {
  static const Duration _overlayAutoHideDelay = Duration(seconds: 2);

  Timer? _progressTimer;
  Timer? _overlayHideTimer;
  double? _dragValueMs;
  bool _controlsVisible = false;
  bool _startedInitialPlayback = false;
  bool _scheduledInitialPlayback = false;
  bool _didApplyViewerVolume = false;
  double? _volumeBeforeViewer;
  bool _muted = false;

  void _setStateSafely(VoidCallback fn) {
    if (!mounted) return;

    final schedulerPhase = SchedulerBinding.instance.schedulerPhase;
    if (schedulerPhase == SchedulerPhase.persistentCallbacks ||
        schedulerPhase == SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(fn);
      });
      return;
    }

    setState(fn);
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChanged);
    _handleControllerChanged();
  }

  @override
  void dispose() {
    _stopProgressTimer();
    _cancelOverlayHideTimer();
    widget.controller.removeListener(_handleControllerChanged);
    if (!widget.ownsController && _volumeBeforeViewer != null) {
      unawaited(widget.controller.setVolume(_volumeBeforeViewer!));
    }
    if (widget.ownsController) {
      widget.controller.dispose();
    }
    super.dispose();
  }

  void _handleControllerChanged() {
    if (!mounted) return;

    final value = widget.controller.value;
    if (value.isInitialized && !_didApplyViewerVolume) {
      _didApplyViewerVolume = true;
      _volumeBeforeViewer = value.volume;
      unawaited(() async {
        await widget.controller.setVolume(1.0);
        if (!mounted) return;
        setState(() {
          _muted = false;
        });
      }());
    }
    if (value.isInitialized && !_startedInitialPlayback) {
      if (value.isPlaying) {
        _startedInitialPlayback = true;
      } else {
        _scheduleInitialPlayback();
      }
    }

    if (value.isPlaying) {
      _startProgressTimer();
    } else {
      _stopProgressTimer();
      _cancelOverlayHideTimer();

      final isNearEnd = value.duration > Duration.zero &&
          value.position >= value.duration - const Duration(milliseconds: 150);
      if (isNearEnd && !_controlsVisible) {
        _setStateSafely(() {
          _controlsVisible = true;
        });
      }
    }
  }

  void _cancelOverlayHideTimer() {
    _overlayHideTimer?.cancel();
    _overlayHideTimer = null;
  }

  void _scheduleOverlayHideTimer() {
    _cancelOverlayHideTimer();
    final v = widget.controller.value;
    if (!v.isInitialized || !v.isPlaying) {
      return;
    }
    _overlayHideTimer = Timer(_overlayAutoHideDelay, () {
      _overlayHideTimer = null;
      if (!mounted) return;
      final current = widget.controller.value;
      if (!current.isInitialized || !current.isPlaying) return;
      _setStateSafely(() {
        _controlsVisible = false;
      });
    });
  }

  void _scheduleInitialPlayback() {
    if (!mounted || _startedInitialPlayback || _scheduledInitialPlayback) {
      return;
    }

    _scheduledInitialPlayback = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _scheduledInitialPlayback = false;
      if (!mounted || _startedInitialPlayback) return;

      final value = widget.controller.value;
      if (!value.isInitialized) return;

      _startedInitialPlayback = true;
      if (value.isPlaying) {
        _startProgressTimer();
        return;
      }

      await _playVideo(hideControls: true);
    });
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
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => AppRouter.pop(context),
                      customBorder: const CircleBorder(),
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: AppConstants.gap16Px.w,
                          top: AppConstants.gap8Px.h,
                          bottom: AppConstants.gap8Px.h,
                          right: AppConstants.gap16Px.w,
                        ),
                        child: Icon(
                          Icons.close,
                          size: 26.d,
                          color: Colors.white,
                        ),
                      ),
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
                          padding: EdgeInsets.fromLTRB(
                            AppConstants.gap16Px.w,
                            AppConstants.gap12Px.h,
                            AppConstants.gap16Px.w,
                            AppConstants.gap20Px.h,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _toggleMute,
                                  customBorder: const CircleBorder(),
                                  child: Padding(
                                    padding:
                                        EdgeInsets.all(AppConstants.gap8Px.w),
                                    child: Icon(
                                      _muted
                                          ? Icons.volume_off_rounded
                                          : Icons.volume_up_rounded,
                                      color: Colors.white,
                                      size: AppConstants.font22Px.d,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: AppConstants.gap4Px.w),
                              Flexible(
                                flex: 0,
                                fit: FlexFit.loose,
                                child: Text(
                                  '${_formatDuration(Duration(milliseconds: sliderValue.round()))} / ${_formatDuration(value.duration)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: AppConstants.font14Px.f,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              SizedBox(width: AppConstants.gap12Px.w),
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: AppConstants.gap4Px.h,
                                    thumbShape: RoundSliderThumbShape(
                                      enabledThumbRadius: AppConstants.gap6Px.d,
                                    ),
                                    overlayShape: RoundSliderOverlayShape(
                                      overlayRadius: AppConstants.gap14Px.d,
                                    ),
                                  ),
                                  child: Slider(
                                    value: sliderValue
                                        .clamp(0.0, sliderMax)
                                        .toDouble(),
                                    max: sliderMax,
                                    activeColor: Colors.white,
                                    inactiveColor: Colors.white24,
                                    onChangeStart: (value) {
                                      _cancelOverlayHideTimer();
                                      _setStateSafely(() {
                                        _dragValueMs = value;
                                      });
                                    },
                                    onChanged: (value) {
                                      _setStateSafely(() {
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
                                      _setStateSafely(() {
                                        _dragValueMs = null;
                                      });
                                      if (mounted &&
                                          widget.controller.value.isPlaying) {
                                        _scheduleOverlayHideTimer();
                                      }
                                    },
                                  ),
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
    final thumbnailUrl = widget.thumbnailUrl?.trim();
    final thumbnailWidth = widget.thumbnailWidth;
    final thumbnailHeight = widget.thumbnailHeight;
    final hasThumbnailAspectRatio = thumbnailWidth != null &&
        thumbnailHeight != null &&
        thumbnailWidth > 0 &&
        thumbnailHeight > 0;

    final placeholder = Stack(
      fit: StackFit.expand,
      children: [
        if (thumbnailUrl != null && thumbnailUrl.isNotEmpty)
          SupabaseImage(
            imageReference: thumbnailUrl,
            bucket: AppConstants.communityStorageBucket,
            fit: BoxFit.cover,
            placeholder: Container(color: Colors.black),
            errorWidget: Container(color: Colors.black),
          )
        else
          Container(color: Colors.black),
        const Center(
          child: SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );

    if (!hasThumbnailAspectRatio) {
      return placeholder;
    }

    return AspectRatio(
      aspectRatio: thumbnailWidth / thumbnailHeight,
      child: placeholder,
    );
  }

  Future<void> _toggleMute() async {
    if (!widget.controller.value.isInitialized) return;

    final nextMuted = !_muted;
    await widget.controller.setVolume(nextMuted ? 0.0 : 1.0);
    if (!mounted) return;
    setState(() {
      _muted = nextMuted;
    });
    if (widget.controller.value.isPlaying) {
      _scheduleOverlayHideTimer();
    }
  }

  void _handleVideoTap(VideoPlayerValue value) {
    if (!value.isInitialized) return;

    if (value.isPlaying && !_controlsVisible) {
      _setStateSafely(() {
        _controlsVisible = true;
      });
      _scheduleOverlayHideTimer();
      return;
    }

    _togglePlayback();
  }

  Future<void> _togglePlayback() async {
    if (!widget.controller.value.isInitialized) return;

    if (widget.controller.value.isPlaying) {
      _cancelOverlayHideTimer();
      await widget.controller.pause();
      if (!mounted) return;
      _setStateSafely(() {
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
    _cancelOverlayHideTimer();
    _setStateSafely(() {
      _controlsVisible = !hideControls;
    });
    if (!hideControls && mounted && widget.controller.value.isPlaying) {
      _scheduleOverlayHideTimer();
    }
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

        _setStateSafely(() {});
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
