import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../providers/video_playback_provider.dart';

class VideoFullscreenPage extends ConsumerStatefulWidget {
  const VideoFullscreenPage({super.key});

  @override
  ConsumerState<VideoFullscreenPage> createState() =>
      _VideoFullscreenPageState();
}

class _VideoFullscreenPageState extends ConsumerState<VideoFullscreenPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controlsController;
  bool _showControls = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();

    _controlsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );

    // Enter landscape + immersive
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WakelockPlus.enable();

    // Mark fullscreen in the provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(videoPlaybackProvider.notifier).setFullscreen(true);
    });

    _autoHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _controlsController.dispose();

    // Restore portrait on exit
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    // Clear fullscreen flag
    ref.read(videoPlaybackProvider.notifier).setFullscreen(false);

    super.dispose();
  }

  void _autoHide() {
    _hideTimer?.cancel();
    if (!_showControls) {
      setState(() => _showControls = true);
      _controlsController.forward();
    }
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      final state = ref.read(videoPlaybackProvider);
      if (state.isPlaying) {
        setState(() => _showControls = false);
        _controlsController.reverse();
      }
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _controlsController.forward();
      _autoHide();
    } else {
      _controlsController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(videoPlaybackProvider);
    final controller = ref.read(videoPlaybackProvider.notifier);

    if (state.controller == null || !state.controller!.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    final vpc = state.controller!;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleControls,
        child: Stack(
          children: [
            // ── Video ──
            Center(
              child: AspectRatio(
                aspectRatio: vpc.value.aspectRatio == 0
                    ? 16 / 9
                    : vpc.value.aspectRatio,
                child: VideoPlayer(vpc),
              ),
            ),

            // ── Controls overlay ──
            AnimatedBuilder(
              animation: _controlsController,
              builder: (context, _) {
                return IgnorePointer(
                  ignoring: _controlsController.value < 0.05,
                  child: Opacity(
                    opacity: _controlsController.value,
                    child: Stack(
                      children: [
                        // Top gradient + back button
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: _Gradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            child: SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.arrow_back,
                                        color: Colors.white,
                                      ),
                                      onPressed: () =>
                                          Navigator.of(context).maybePop(),
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        state.currentTitle ??
                                            'No video selected',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Center play/pause
                        Center(
                          child: _BigPlayBtn(
                            isPlaying: state.isPlaying,
                            size: 72,
                            onTap: () {
                              controller.togglePlay();
                              _autoHide();
                            },
                          ),
                        ),

                        // Bottom: progress + times
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: _Gradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            child: SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      _fmt(vpc.value.position),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: SliderTheme(
                                        data: SliderTheme.of(context).copyWith(
                                          activeTrackColor: const Color(
                                            0xFF6bb6ff,
                                          ),
                                          inactiveTrackColor: Colors.white24,
                                          thumbColor: Colors.white,
                                          overlayColor: const Color(
                                            0xFF6bb6ff,
                                          ).withValues(alpha: 0.25),
                                          trackHeight: 3,
                                          thumbShape:
                                              const RoundSliderThumbShape(
                                                enabledThumbRadius: 6,
                                              ),
                                        ),
                                        child: Slider(
                                          value: vpc
                                              .value
                                              .position
                                              .inMilliseconds
                                              .toDouble()
                                              .clamp(
                                                0,
                                                vpc
                                                    .value
                                                    .duration
                                                    .inMilliseconds
                                                    .toDouble(),
                                              ),
                                          max:
                                              vpc.value.duration.inMilliseconds
                                                      .toDouble() >
                                                  0
                                              ? vpc
                                                    .value
                                                    .duration
                                                    .inMilliseconds
                                                    .toDouble()
                                              : 1.0,
                                          onChangeStart: (_) => _autoHide(),
                                          onChanged: (val) {
                                            vpc.seekTo(
                                              Duration(
                                                milliseconds: val.toInt(),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _fmt(vpc.value.duration),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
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
// Helpers
// ─────────────────────────────────────────────
class _Gradient extends StatelessWidget {
  final Alignment begin;
  final Alignment end;
  final Widget child;

  const _Gradient({
    required this.begin,
    required this.end,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: begin,
          end: end,
          colors: [Colors.black.withValues(alpha: 0.7), Colors.transparent],
        ),
      ),
      child: child,
    );
  }
}

class _BigPlayBtn extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback onTap;
  final double size;

  const _BigPlayBtn({
    required this.isPlaying,
    required this.onTap,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.45),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, anim) =>
              ScaleTransition(scale: anim, child: child),
          child: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            key: ValueKey(isPlaying),
            color: Colors.white,
            size: size * 0.55,
          ),
        ),
      ),
    );
  }
}
