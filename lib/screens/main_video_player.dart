import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:v_media/models/video_item.dart';
import 'package:v_media/widgets/controls_overlay.dart';
import 'package:v_media/widgets/gesture_overlay.dart';
import 'package:v_media/widgets/next_video_card.dart';
import 'package:v_media/widgets/settings_bottomsheet.dart';
import 'package:video_player/video_player.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class MainVideoPlayer extends ConsumerStatefulWidget {
  final String? networkUrl;
  final VideoItem? videoItem;
  final String? title;
  final String? artist;
  final String? thumbnail;
  final bool isLive;
  final List<NextVideo>? upNext;

  const MainVideoPlayer.network({
    super.key,
    required String url,
    required String this.title,
    this.artist,
    this.thumbnail,
    this.isLive = false,
    this.upNext,
  }) : networkUrl = url,
       videoItem = null;

  const MainVideoPlayer.local({
    super.key,
    required VideoItem video,
    this.title,
    this.artist,
    this.thumbnail,
    this.isLive = false,
    this.upNext,
  }) : videoItem = video,
       networkUrl = null;

  @override
  ConsumerState<MainVideoPlayer> createState() => _MainVideoPlayerState();
}

class _MainVideoPlayerState extends ConsumerState<MainVideoPlayer>
    with TickerProviderStateMixin {
  String get _displayTitle =>
      widget.title ?? widget.videoItem?.title ?? 'Video';

  late VideoPlayerController _controller;
  late AnimationController _controlsFadeController;
  late AnimationController _doubleTapController;
  late AnimationController _centerIconController;

  bool _isInitialized = false;
  bool _showControls = true;
  bool _isFullscreen = false;
  bool _isLocked = false;

  Timer? _hideTimer;
  String? _error;

  // Gesture feedback
  double? _seekPreviewTarget; // seconds
  double? _brightnessPreview; // 0..1
  double? _volumePreview; // 0..1

  @override
  void initState() {
    super.initState();

    _controlsFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0,
    );

    _doubleTapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _centerIconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _initPlayer();
    _autoHideControls();
  }

  Future<void> _initPlayer() async {
    try {
      if (widget.networkUrl != null) {
        // ── Network source ──
        _controller = VideoPlayerController.networkUrl(
          Uri.parse(widget.networkUrl!),
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
        );
      } else if (widget.videoItem != null) {
        // ── Local source ──
        final file = await widget.videoItem!.file;
        if (file == null) {
          throw Exception('Could not read video file from device');
        }
        _controller = VideoPlayerController.file(
          file,
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
        );
      } else {
        throw Exception('No video source provided');
      }

      await _controller.initialize();
      _controller.addListener(_onPlayerTick);
      await _controller.play();

      await WakelockPlus.enable();
      await ScreenBrightness.instance.application;
      VolumeController.instance.showSystemUI = false;

      if (!mounted) return;
      setState(() => _isInitialized = true);
    } catch (e) {
      debugPrint('Video init failed: $e');
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  void _onPlayerTick() {
    if (!mounted) return;
    setState(() {});
  }

  // ─────────────────────────────────────────────
  // Auto-hide controls
  // ─────────────────────────────────────────────
  void _autoHideControls() {
    _hideTimer?.cancel();
    if (!_showControls) {
      setState(() => _showControls = true);
      _controlsFadeController.forward();
    }
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _controller.value.isPlaying && !_isLocked) {
        setState(() => _showControls = false);
        _controlsFadeController.reverse();
      }
    });
  }

  void _toggleControls() {
    if (_isLocked) return;
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _controlsFadeController.forward();
      _autoHideControls();
    } else {
      _controlsFadeController.reverse();
    }
  }

  // ─────────────────────────────────────────────
  // Gesture handlers
  // ─────────────────────────────────────────────
  void _onDoubleTapDown(TapDownDetails details) {
    final dx = details.localPosition.dx;
    final width = MediaQuery.of(context).size.width;
    final isLeft = dx < width / 2;

    final current = _controller.value.position;
    final duration = _controller.value.duration;
    final jump = Duration(seconds: isLeft ? -10 : 10);
    var target = current + jump;
    if (target < Duration.zero) target = Duration.zero;
    if (target > duration) target = duration;

    _controller.seekTo(target);
    setState(() => _seekPreviewTarget = target.inSeconds.toDouble());
    _centerIconController.forward(from: 0).then((_) {
      if (mounted) setState(() => _seekPreviewTarget = null);
    });
  }

  void _onVerticalDragUpdate(
    DragUpdateDetails details,
    bool isLeft,
    double screenHeight,
  ) {
    final delta = -details.delta.dy / screenHeight;

    if (isLeft) {
      final current = _brightnessPreview ?? 0.5;
      final next = (current + delta).clamp(0.0, 1.0);
      ScreenBrightness.instance.setApplicationScreenBrightness(next);
      setState(() {
        _brightnessPreview = next;
        _volumePreview = null;
      });
    } else {
      final current = _volumePreview ?? 0.5;
      final next = (current + delta).clamp(0.0, 1.0);
      VolumeController.instance.setVolume(next);
      setState(() {
        _volumePreview = next;
        _brightnessPreview = null;
      });
    }
  }

  void _onVerticalDragEnd(DragEndDetails _) {
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _brightnessPreview = null;
          _volumePreview = null;
        });
      }
    });
  }

  // ─────────────────────────────────────────────
  // Playback actions
  // ─────────────────────────────────────────────
  void _togglePlay() {
    if (_controller.value.isPlaying) {
      _controller.pause();
      setState(() => _showControls = true);
      _controlsFadeController.forward();
      _hideTimer?.cancel();
    } else {
      _controller.play();
      _autoHideControls();
    }
  }

  void _seekBy(Duration offset) {
    final pos = _controller.value.position + offset;
    final target = pos < Duration.zero
        ? Duration.zero
        : pos > _controller.value.duration
        ? _controller.value.duration
        : pos;
    _controller.seekTo(target);
    _autoHideControls();
  }

  Future<void> _toggleFullscreen() async {
    setState(() => _isFullscreen = !_isFullscreen);
    if (_isFullscreen) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  // ─────────────────────────────────────────────
  // Lifecycle
  // ─────────────────────────────────────────────
  @override
  void dispose() {
    _hideTimer?.cancel();
    _controlsFadeController.dispose();
    _doubleTapController.dispose();
    _centerIconController.dispose();
    _controller.removeListener(_onPlayerTick);
    _controller.dispose();
    WakelockPlus.disable();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: _error != null
          ? _ErrorView(error: _error!)
          : !_isInitialized
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _buildBody(size),
    );
  }

  Widget _buildBody(Size size) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Video ──
        Center(
          child: AspectRatio(
            aspectRatio: _controller.value.aspectRatio,
            child: VideoPlayer(_controller),
          ),
        ),

        // ── Gesture overlay (taps, double-taps, drags) ──
        if (!_isLocked)
          GestureOverlay(
            onTap: _toggleControls,
            onDoubleTapDown: _onDoubleTapDown,
            onVerticalDragUpdate: (details, isLeft) =>
                _onVerticalDragUpdate(details, isLeft, size.height),
            onVerticalDragEnd: _onVerticalDragEnd,
          ),

        // ── Center feedback (seek preview, play/pause flash) ──
        _CenterFeedback(
          seekTarget: _seekPreviewTarget,
          brightness: _brightnessPreview,
          volume: _volumePreview,
          animation: _centerIconController,
        ),

        // ── Controls overlay ──
        PlayerControlsOverlay(
          controller: _controller,
          animation: _controlsFadeController,
          title: _displayTitle,
          artist: widget.artist,
          isLive: widget.isLive,
          isFullscreen: _isFullscreen,
          isLocked: _isLocked,
          onBack: () => Navigator.of(context).maybePop(),
          onPlayPause: _togglePlay,
          onSeekBack: () => _seekBy(const Duration(seconds: -10)),
          onSeekForward: () => _seekBy(const Duration(seconds: 10)),
          onToggleFullscreen: _toggleFullscreen,
          onToggleLock: () {
            setState(() {
              _isLocked = !_isLocked;
              if (_isLocked) {
                _showControls = false;
                _controlsFadeController.reverse();
              }
            });
          },
          onOpenSettings: () {
            showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              builder: (_) => PlayerSettingsSheet(controller: _controller),
            );
          },
          onUserInteraction: _autoHideControls,
        ),

        // ── Next video card (bottom-right, like YouTube) ──
        if (!_isFullscreen &&
            widget.upNext != null &&
            widget.upNext!.isNotEmpty)
          Positioned(
            right: 12,
            bottom: 90,
            child: NextVideoCard(
              video: widget.upNext!.first,
              onTap: () {
                final next = widget.upNext!.first;

                // Push a new player for the next video, keeping the queue
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => next.isLocal
                        ? MainVideoPlayer.local(
                            video: next.videoItem!,
                            title: next.title,
                            upNext: widget.upNext!.sublist(1),
                          )
                        : MainVideoPlayer.network(
                            url: next.networkUrl!,
                            title: next.title,
                            thumbnail: next.thumbnail,
                            upNext: widget.upNext!.sublist(1),
                          ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Center feedback overlay
// ─────────────────────────────────────────────
class _CenterFeedback extends StatelessWidget {
  final double? seekTarget;
  final double? brightness;
  final double? volume;
  final Animation<double> animation;

  const _CenterFeedback({
    required this.seekTarget,
    required this.brightness,
    required this.volume,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    if (seekTarget == null && brightness == null && volume == null) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: Center(
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final opacity = 1.0 - animation.value * 0.6;
            return Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: seekTarget != null
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.fast_forward_rounded,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _fmt(Duration(seconds: seekTarget!.toInt())),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            brightness != null
                                ? Icons.brightness_6_rounded
                                : Icons.volume_up_rounded,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 80,
                            child: LinearProgressIndicator(
                              value: brightness ?? volume ?? 0,
                              backgroundColor: Colors.white24,
                              valueColor: const AlwaysStoppedAnimation(
                                Colors.white,
                              ),
                              minHeight: 4,
                            ),
                          ),
                        ],
                      ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

// ─────────────────────────────────────────────
// Error view
// ─────────────────────────────────────────────
class _ErrorView extends StatelessWidget {
  final String error;
  const _ErrorView({required this.error});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 56),
            const SizedBox(height: 12),
            const Text(
              'Playback error',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: const TextStyle(color: Colors.white60, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Go back'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// NextVideo model
// ─────────────────────────────────────────────
class NextVideo {
  final String id;
  final String title;
  final String? thumbnail; // nullable now — local has none
  final String? networkUrl; // nullable — local has none
  final VideoItem? videoItem; // nullable — network has none

  const NextVideo.network({
    required this.id,
    required this.title,
    required String url,
    this.thumbnail,
  }) : networkUrl = url,
       videoItem = null;

  const NextVideo.local({
    required this.id,
    required this.title,
    required VideoItem video,
  }) : videoItem = video,
       networkUrl = null,
       thumbnail = null;

  bool get isLocal => videoItem != null;
}
