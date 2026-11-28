import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class PlayerControlsOverlay extends StatelessWidget {
  final VideoPlayerController controller;
  final Animation<double> animation;
  final String title;
  final String? artist;
  final bool isLive;
  final bool isFullscreen;
  final bool isLocked;
  final VoidCallback onBack;
  final VoidCallback onPlayPause;
  final VoidCallback onSeekBack;
  final VoidCallback onSeekForward;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onToggleLock;
  final VoidCallback onOpenSettings;
  final VoidCallback onUserInteraction;

  const PlayerControlsOverlay({
    super.key,
    required this.controller,
    required this.animation,
    required this.title,
    this.artist,
    required this.isLive,
    required this.isFullscreen,
    required this.isLocked,
    required this.onBack,
    required this.onPlayPause,
    required this.onSeekBack,
    required this.onSeekForward,
    required this.onToggleFullscreen,
    required this.onToggleLock,
    required this.onOpenSettings,
    required this.onUserInteraction,
  });

  @override
  Widget build(BuildContext context) {
    final v = controller.value;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return IgnorePointer(
          ignoring: animation.value < 0.05,
          child: Opacity(
            opacity: animation.value,
            child: Stack(
              children: [
                // Top gradient
                _gradient(top: true),
                // Bottom gradient
                _gradient(top: false),

                // Top bar — back, title, settings
                SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: onBack,
                              icon: const Icon(
                                Icons.arrow_back,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  if (artist != null)
                                    Text(
                                      artist!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.7,
                                        ),
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: onOpenSettings,
                              icon: const Icon(
                                Icons.settings,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),

                      // Center — big play/pause
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _BigBtn(
                            icon: Icons.replay_10_rounded,
                            onTap: onSeekBack,
                          ),
                          const SizedBox(width: 40),
                          _BigBtn(
                            icon: v.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 44,
                            onTap: onPlayPause,
                          ),
                          const SizedBox(width: 40),
                          _BigBtn(
                            icon: Icons.forward_10_rounded,
                            onTap: onSeekForward,
                          ),
                        ],
                      ),

                      const Spacer(),

                      // Bottom — progress + lock + fullscreen
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Column(
                          children: [
                            if (!isLive)
                              _ProgressBar(
                                controller: controller,
                                onUserInteraction: onUserInteraction,
                              ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                if (!isLive) ...[
                                  Text(
                                    _fmt(v.position),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const Text(
                                    ' / ',
                                    style: TextStyle(color: Colors.white54),
                                  ),
                                  Text(
                                    _fmt(v.duration),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                ] else
                                  const _LiveBadge(),
                                const Spacer(),
                                IconButton(
                                  onPressed: onToggleLock,
                                  icon: Icon(
                                    isLocked ? Icons.lock : Icons.lock_open,
                                    color: Colors.white,
                                  ),
                                ),
                                IconButton(
                                  onPressed: onToggleFullscreen,
                                  icon: Icon(
                                    isFullscreen
                                        ? Icons.fullscreen_exit
                                        : Icons.fullscreen,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Locked indicator
                if (isLocked)
                  Positioned(
                    top: 80,
                    right: 20,
                    child: GestureDetector(
                      onTap: onToggleLock,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Icon(
                          Icons.lock,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _gradient({required bool top}) {
    return Positioned(
      top: top ? 0 : null,
      bottom: top ? null : 0,
      left: 0,
      right: 0,
      height: 120,
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              colors: [
                Colors.black.withValues(alpha: 0.65),
                Colors.transparent,
              ],
            ),
          ),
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

class _BigBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const _BigBtn({required this.icon, required this.onTap, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: size),
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.red,
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Text(
        'LIVE',
        style: TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final VideoPlayerController controller;
  final VoidCallback onUserInteraction;

  const _ProgressBar({
    required this.controller,
    required this.onUserInteraction,
  });

  @override
  Widget build(BuildContext context) {
    final v = controller.value;
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        activeTrackColor: Colors.red,
        inactiveTrackColor: Colors.white24,
        thumbColor: Colors.red,
        overlayColor: Colors.red.withValues(alpha: 0.3),
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      child: Slider(
        value: v.position.inMilliseconds.toDouble().clamp(
          0.0,
          v.duration.inMilliseconds.toDouble(),
        ),
        max: v.duration.inMilliseconds.toDouble().clamp(1.0, double.infinity),
        onChangeStart: (_) => onUserInteraction(),
        onChanged: (val) {
          controller.seekTo(Duration(milliseconds: val.toInt()));
        },
      ),
    );
  }
}
