import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'package:v_media/providers/online_playback_provider.dart';

class PlayerControlsWidget extends ConsumerStatefulWidget {
  final double sheetProgress;

  const PlayerControlsWidget({super.key, this.sheetProgress = 0.0});

  @override
  ConsumerState<PlayerControlsWidget> createState() =>
      _PlayerControlsWidgetState();
}

class _PlayerControlsWidgetState extends ConsumerState<PlayerControlsWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final playbackState = ref.watch(playbackControllerProvider);
    final controller = ref.read(playbackControllerProvider.notifier);
    final t = widget.sheetProgress; // 0..1 compactness

    // Pulse animation
    if (playbackState.isPlaying && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!playbackState.isPlaying && _pulseController.isAnimating) {
      _pulseController.stop();
    }

    final duration = playbackState.duration ?? Duration.zero;
    final position = playbackState.position;

    // Interpolated values based on sheet progress
    final artSize = lerpDouble(140, 0, t)!; // art shrinks to 0
    final artOpacity = (1 - t * 1.5).clamp(0.0, 1.0); // fades out early
    final outerPadding = lerpDouble(20, 10, t)!;
    final borderRadius = lerpDouble(28, 20, t)!;
    final titleSize = lerpDouble(20, 15, t)!;
    final subtitleSize = lerpDouble(14, 11, t)!;
    final seekOpacity = (1 - t * 1.8).clamp(0.0, 1.0);
    final playButtonSize = lerpDouble(72, 48, t)!;
    final verticalSpacing = lerpDouble(16, 4, t)!;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      margin: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: lerpDouble(8, 4, t)!,
      ),
      padding: EdgeInsets.all(outerPadding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.12),
            Colors.white.withValues(alpha: 0.05),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Album art (collapses away) ──
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            child: artSize < 4
                ? const SizedBox.shrink()
                : Opacity(
                    opacity: artOpacity,
                    child: ScaleTransition(
                      scale: _pulseAnimation,
                      child: _AlbumArt(
                        songId: playbackState.currentSongId,
                        isPlaying: playbackState.isPlaying,
                        size: artSize,
                      ),
                    ),
                  ),
          ),
          SizedBox(height: artSize < 4 ? 0 : verticalSpacing),

          // ── Track info ──
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.3),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey(playbackState.currentTitle),
              children: [
                Text(
                  playbackState.currentTitle ?? 'No track selected',
                  style: TextStyle(
                    fontSize: titleSize,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  playbackState.currentArtist ?? 'Unknown Artist',
                  style: TextStyle(
                    fontSize: subtitleSize,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          SizedBox(height: verticalSpacing),

          // ── Seek bar (fades early) ──
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: seekOpacity,
            child: IgnorePointer(
              ignoring: seekOpacity < 0.1,
              child: Column(
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: Colors.white,
                      inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
                      thumbColor: Colors.white,
                      overlayColor: Colors.white.withValues(alpha: 0.2),
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                    ),
                    child: Slider(
                      value: position.inSeconds.toDouble().clamp(
                        0.0,
                        duration.inSeconds.toDouble(),
                      ),
                      max: duration.inSeconds.toDouble().clamp(
                        1.0,
                        double.infinity,
                      ),
                      onChanged: duration.inSeconds > 0
                          ? (value) => controller.seek(
                              Duration(seconds: value.toInt()),
                            )
                          : null,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatDuration(position),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                        Text(
                          _formatDuration(duration),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Controls row (always visible, shrinks) ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ControlButton(
                icon: Icons.shuffle_rounded,
                isActive: playbackState.isShuffled,
                onTap: controller.toggleShuffle,
                size: 20,
              ),
              _ControlButton(
                icon: Icons.skip_previous_rounded,
                onTap: controller.previous,
                size: 28,
              ),
              _AnimatedPlayButton(
                isLoading: playbackState.isLoading,
                isPlaying: playbackState.isPlaying,
                size: playButtonSize,
                onTap: () {
                  if (playbackState.isPlaying) {
                    controller.pause();
                  } else {
                    controller.resume();
                  }
                },
              ),
              _ControlButton(
                icon: Icons.skip_next_rounded,
                onTap: controller.next,
                size: 28,
              ),
              _ControlButton(
                icon: playbackState.repeatMode == RepeatMode.one
                    ? Icons.repeat_one_rounded
                    : Icons.repeat_rounded,
                isActive: playbackState.repeatMode != RepeatMode.off,
                onTap: controller.cycleRepeatMode,
                size: 20,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Helpers ──
double? lerpDouble(num? a, num? b, double t) {
  if (a == null && b == null) return null;
  a ??= 0;
  b ??= 0;
  return a + (b - a) * t;
}

// ── Play button (now size-parameterized) ──
class _AnimatedPlayButton extends StatefulWidget {
  final bool isLoading;
  final bool isPlaying;
  final VoidCallback onTap;
  final double size;

  const _AnimatedPlayButton({
    required this.isLoading,
    required this.isPlaying,
    required this.onTap,
    this.size = 72,
  });

  @override
  State<_AnimatedPlayButton> createState() => _AnimatedPlayButtonState();
}

class _AnimatedPlayButtonState extends State<_AnimatedPlayButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
      lowerBound: 0.9,
      upperBound: 1.0,
      value: 1.0,
    );
    _scaleAnim = _controller;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.reverse(),
      onTapUp: (_) {
        _controller.forward();
        widget.onTap();
      },
      onTapCancel: () => _controller.forward(),
      child: ScaleTransition(
        scale: _scaleAnim,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6a11cb), Color(0xFF2575fc)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2575fc).withValues(alpha: 0.5),
                blurRadius: widget.size * 0.28,
                spreadRadius: 1,
              ),
            ],
          ),
          child: widget.isLoading
              ? Padding(
                  padding: EdgeInsets.all(widget.size * 0.3),
                  child: const CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                  ),
                )
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Icon(
                    widget.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    key: ValueKey(widget.isPlaying),
                    size: widget.size * 0.55,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }
}

// ── Control button ──
class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool isActive;

  const _ControlButton({
    required this.icon,
    required this.onTap,
    this.size = 24,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(50),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isActive)
                Positioned(
                  bottom: 4,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2575fc),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2575fc).withValues(alpha: 0.9),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
              Icon(
                icon,
                size: size,
                color: isActive ? const Color(0xFF6bb6ff) : Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Album art (parameterized size) ──
class _AlbumArt extends StatelessWidget {
  final int? songId;
  final bool isPlaying;
  final double size;

  const _AlbumArt({this.songId, required this.isPlaying, this.size = 140});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: isPlaying
                ? const Color(0xFF2575fc).withValues(alpha: 0.4)
                : Colors.black.withValues(alpha: 0.3),
            blurRadius: isPlaying ? 30 : 15,
            spreadRadius: isPlaying ? 4 : 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: songId != null
            ? QueryArtworkWidget(
                id: songId!,
                type: ArtworkType.AUDIO,
                artworkBorder: BorderRadius.circular(20),
                artworkFit: BoxFit.cover,
                nullArtworkWidget: _defaultArt(),
              )
            : _defaultArt(),
      ),
    );
  }

  Widget _defaultArt() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF533483), Color(0xFF0f3460)],
        ),
      ),
      child: Icon(Icons.music_note, size: size * 0.4, color: Colors.white54),
    );
  }
}
