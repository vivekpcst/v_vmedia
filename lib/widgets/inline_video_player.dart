import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:v_media/screens/full_screen_video.dart';
import 'package:v_media/widgets/settings_bottomsheet.dart';
import 'package:video_player/video_player.dart';
import '../../providers/video_playback_provider.dart';

class InlineVideoPlayer extends ConsumerWidget {
  final double sheetProgress;
  final VoidCallback? onTogglePiP;

  const InlineVideoPlayer({
    super.key,
    this.sheetProgress = 0.0,
    this.onTogglePiP,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(videoPlaybackProvider);
    final controller = ref.read(videoPlaybackProvider.notifier);
    final t = sheetProgress.clamp(0.0, 1.0);

    // Empty / error / normal all render inside whatever height the parent gives.
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.maxHeight;
        final outerPadding = lerpDouble(10, 6, t)!;
        final radius = lerpDouble(20, 12, t)!;

        // Video takes most of the space, title gets a small slice below.
        final showTitle = t < 0.85 && availableHeight > 110;
        final titleSpace = showTitle ? 26.0 : 0.0;
        final videoHeight = (availableHeight - outerPadding * 2 - titleSpace)
            .clamp(0.0, double.infinity);

        // ── Empty ──
        if (!state.isInitialized && state.current == null) {
          return _container(
            padding: outerPadding,
            radius: radius,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.play_circle_outline,
                    color: Colors.white38,
                    size: videoHeight < 100 ? 28 : 42,
                  ),
                  if (videoHeight >= 100) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Tap a video to start',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        // ── Error ──
        if (state.error != null) {
          return _container(
            padding: outerPadding,
            radius: radius,
            color: Colors.red.withValues(alpha: 0.15),
            borderColor: Colors.red.withValues(alpha: 0.4),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  state.error!,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          );
        }

        // ── Normal player ──
        final videoOpacity = (1 - t * 1.6).clamp(0.0, 1.0);

        return _container(
          padding: outerPadding,
          radius: radius,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Video with overlaid controls
              Expanded(
                child: Opacity(
                  opacity: videoOpacity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(radius - 4),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildVideoSurface(state),
                        if (state.isLocked)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () => ref
                                  .read(videoPlaybackProvider.notifier)
                                  .setLock(false),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.lock,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),

                        if (videoOpacity > 0.1 && !state.isLocked)
                          _ControlsOverlay(
                            state: state,
                            onSeekBack: () {
                              final target =
                                  state.position - const Duration(seconds: 10);
                              controller.seek(
                                target < Duration.zero ? Duration.zero : target,
                              );
                            },
                            onSeekForward: () {
                              final target =
                                  state.position + const Duration(seconds: 10);
                              controller.seek(
                                target > state.duration
                                    ? state.duration
                                    : target,
                              );
                            },
                            onTogglePlay: controller.togglePlay,
                            onToggleFullscreen: () {
                              Navigator.of(context).push(
                                PageRouteBuilder(
                                  opaque: true,
                                  pageBuilder: (_, __, ___) =>
                                      const VideoFullscreenPage(),
                                  transitionsBuilder: (_, anim, __, child) =>
                                      FadeTransition(
                                        opacity: anim,
                                        child: child,
                                      ),
                                  transitionDuration: const Duration(
                                    milliseconds: 220,
                                  ),
                                ),
                              );
                            },
                            onToggleLock: () {
                              // Lock controls — hides everything except the video
                              ref
                                  .read(videoPlaybackProvider.notifier)
                                  .toggleLock();
                            },
                            onOpenSettings: () {
                              showModalBottomSheet(
                                context: context,
                                backgroundColor: Colors.transparent,
                                builder: (_) => PlayerSettingsSheet(
                                  controller: state.controller!,
                                ),
                              );
                            },
                            onTogglePiP: () => onTogglePiP,
                            // onTogglePiP: () => state.controller!.,
                          ),

                        if (t < 0.5 && state.isInitialized)
                          Positioned(
                            left: 8,
                            right: 8,
                            bottom: 4,
                            child: _InlineProgressBar(
                              controller: state.controller!,
                              onSeek: (pos) => controller.seek(pos),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // Title — small slice at the bottom
              if (showTitle && videoOpacity > 0.1) ...[
                const SizedBox(height: 4),
                Text(
                  state.currentTitle ?? 'No video selected',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _container({
    required double padding,
    required double radius,
    required Widget child,
    Color? color,
    Color? borderColor,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: color ?? Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? Colors.white.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildVideoSurface(VideoPlaybackState state) {
    if (state.isLoading) {
      return const ColoredBox(
        color: Colors.black45,
        child: Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
        ),
      );
    }

    if (state.controller != null && state.controller!.value.isInitialized) {
      return Center(
        child: AspectRatio(
          aspectRatio: state.controller!.value.aspectRatio == 0
              ? 16 / 9
              : state.controller!.value.aspectRatio,
          child: VideoPlayer(state.controller!),
        ),
      );
    }

    return const ColoredBox(
      color: Colors.black26,
      child: Center(
        child: Icon(Icons.movie_outlined, color: Colors.white24, size: 40),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Controls overlay (floating on video)
// ─────────────────────────────────────────────
class _ControlsOverlay extends StatelessWidget {
  final VideoPlaybackState state;
  final VoidCallback onSeekBack;
  final VoidCallback onSeekForward;
  final VoidCallback onTogglePlay;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onToggleLock;
  final VoidCallback onOpenSettings;
  final VoidCallback onTogglePiP;

  const _ControlsOverlay({
    required this.state,
    required this.onSeekBack,
    required this.onSeekForward,
    required this.onTogglePlay,
    required this.onToggleFullscreen,
    required this.onToggleLock,
    required this.onOpenSettings,
    required this.onTogglePiP,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Dark gradient at bottom for readability
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 90,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.7),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),

        // Dark gradient at top for top-row buttons
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 60,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.55),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),

        // ── Top-right buttons ──
        Positioned(
          top: 6,
          right: 6,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MiniBtn(
                icon: Icons.lock_outline_rounded,
                size: 34,
                onTap: onToggleLock,
              ),
              const SizedBox(width: 4),
              _MiniBtn(
                icon: Icons.settings_rounded,
                size: 34,
                onTap: onOpenSettings,
              ),
            ],
          ),
        ),

        // ── Center: seek back / play / seek forward ──
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MiniBtn(icon: Icons.replay_10_rounded, onTap: onSeekBack),
              const SizedBox(width: 16),
              _BigPlayBtn(isPlaying: state.isPlaying, onTap: onTogglePlay),
              const SizedBox(width: 16),
              _MiniBtn(icon: Icons.forward_10_rounded, onTap: onSeekForward),
            ],
          ),
        ),

        // ── Bottom-right: fullscreen button ──
        Positioned(
          bottom: 6,
          right: 6,
          child: _MiniBtn(
            icon: Icons.fullscreen_rounded,
            size: 34,
            onTap: onToggleFullscreen,
          ),
        ),
        Positioned(
          bottom: 6,
          left: 6,
          child: _MiniBtn(
            icon: Icons.picture_in_picture_alt_rounded,
            size: 34,
            onTap: onTogglePiP, // use a callback, not _sheetController
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Small helpers
// ─────────────────────────────────────────────
double? lerpDouble(num? a, num? b, double t) {
  if (a == null && b == null) return null;
  a ??= 0;
  b ??= 0;
  return a + (b - a) * t;
}

class _MiniBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const _MiniBtn({required this.icon, required this.onTap, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.55),
      ),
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
    this.size = 52,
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
          gradient: const LinearGradient(
            colors: [Color(0xFF6a11cb), Color(0xFF2575fc)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2575fc).withValues(alpha: 0.5),
              blurRadius: size * 0.3,
              spreadRadius: 1,
            ),
          ],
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

class _InlineProgressBar extends StatelessWidget {
  final VideoPlayerController controller;
  final void Function(Duration) onSeek;

  const _InlineProgressBar({required this.controller, required this.onSeek});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final v = controller.value;
        final duration = v.duration.inMilliseconds.toDouble();
        final position = v.position.inMilliseconds.toDouble();

        return Row(
          children: [
            SizedBox(width: 40),
            Text(
              _fmt(v.position),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w500,
                shadows: [Shadow(blurRadius: 4, color: Colors.black87)],
              ),
            ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: const Color(0xFF6bb6ff),
                  inactiveTrackColor: Colors.white24,
                  thumbColor: Colors.white,
                  overlayColor: const Color(0xFF6bb6ff).withValues(alpha: 0.25),
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 5,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 12,
                  ),
                ),
                child: Slider(
                  value: position.clamp(0.0, duration <= 0 ? 1.0 : duration),
                  max: duration > 0 ? duration : 1.0,
                  onChanged: (val) =>
                      onSeek(Duration(milliseconds: val.toInt())),
                ),
              ),
            ),
            Text(
              _fmt(v.duration),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w500,
                shadows: [Shadow(blurRadius: 4, color: Colors.black87)],
              ),
            ),
            SizedBox(width: 40),
          ],
        );
      },
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
