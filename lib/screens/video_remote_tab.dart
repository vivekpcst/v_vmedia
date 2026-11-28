import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/video_playback_provider.dart';

class RemoteVideo {
  final String id;
  final String title;
  final String url;
  final String? thumbnailUrl;
  final Duration? duration;

  const RemoteVideo({
    required this.id,
    required this.title,
    required this.url,
    this.thumbnailUrl,
    this.duration,
  });
}

class VideoRemoteTab extends ConsumerStatefulWidget {
  final ScrollController? externalScrollController;

  const VideoRemoteTab({super.key, this.externalScrollController});

  @override
  ConsumerState<VideoRemoteTab> createState() => _VideoRemoteTabState();
}

class _VideoRemoteTabState extends ConsumerState<VideoRemoteTab>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;

  // Demo remote videos — swap for an API-backed provider later
  final List<RemoteVideo> _videos = const [
    RemoteVideo(
      id: 'r1',
      title: 'Flutter Demo — Butterfly',
      url:
          'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4',
    ),
    RemoteVideo(
      id: 'r2',
      title: 'Big Buck Bunny',
      url:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
    ),
    RemoteVideo(
      id: 'r3',
      title: 'Sintel Trailer',
      url:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/Sintel.mp4',
    ),
    RemoteVideo(
      id: 'r4',
      title: 'Elephant Dream',
      url:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_videos.isEmpty) {
      return const Center(
        child: Text(
          'No remote videos available.',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return CustomScrollView(
      // ⭐ The important part — use the external controller when provided
      controller: widget.externalScrollController,
      physics: const AlwaysScrollableScrollPhysics(
        parent: ClampingScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.cloud_queue_rounded,
                  color: Colors.white70,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  '${_videos.length} Remote Videos',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: _videos.length,
          itemBuilder: (context, index) {
            final video = _videos[index];
            final state = ref.watch(videoPlaybackProvider);
            // final isCurrent = state.current?.id == video.id;
            final isCurrent = state.currentId == video.id;

            final start = (index * 0.08).clamp(0.0, 0.6);
            final anim = CurvedAnimation(
              parent: _c,
              curve: Interval(
                start,
                (start + 0.4).clamp(0.0, 1.0),
                curve: Curves.easeOutCubic,
              ),
            );

            return FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.3, 0),
                  end: Offset.zero,
                ).animate(anim),
                child: _RemoteVideoTile(
                  video: video,
                  isCurrent: isCurrent,
                  isPlaying: isCurrent && state.isPlaying,
                  onTap: () {
                    // Play in the pinned player above
                    ref
                        .read(videoPlaybackProvider.notifier)
                        .playNetwork(
                          video.url,
                          id: video.id,
                          title: video.title,
                        );
                  },
                ),
              ),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Tile
// ─────────────────────────────────────────────
class _RemoteVideoTile extends StatelessWidget {
  final RemoteVideo video;
  final bool isCurrent;
  final bool isPlaying;
  final VoidCallback onTap;

  const _RemoteVideoTile({
    required this.video,
    required this.isCurrent,
    required this.isPlaying,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.05),
        border: Border.all(
          color: isCurrent
              ? const Color(0xFF2575fc).withValues(alpha: 0.6)
              : Colors.white.withValues(alpha: 0.08),
          width: isCurrent ? 1.5 : 1,
        ),
        boxShadow: isCurrent
            ? [
                BoxShadow(
                  color: const Color(0xFF2575fc).withValues(alpha: 0.25),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                // Thumbnail / icon
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 72,
                    height: 52,
                    color: Colors.white.withValues(alpha: 0.08),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (video.thumbnailUrl != null)
                          Image.network(
                            video.thumbnailUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox(),
                          ),
                        Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: isCurrent
                                  ? const Color(
                                      0xFF2575fc,
                                    ).withValues(alpha: 0.75)
                                  : Colors.black.withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isCurrent && isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Title + badge
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isCurrent
                              ? const Color(0xFF6bb6ff)
                              : Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.cloud_queue_rounded,
                            size: 12,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Stream',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                          if (video.duration != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              '•',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _fmt(video.duration!),
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: Colors.white38,
                ),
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
