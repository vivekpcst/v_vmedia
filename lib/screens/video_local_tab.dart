import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:v_media/models/video_item.dart';
import 'package:v_media/providers/video_playback_provider.dart';
import 'package:v_media/providers/video_provider.dart';

class VideoLocalTab extends ConsumerStatefulWidget {
  final ScrollController? externalScrollController;
  const VideoLocalTab({super.key, this.externalScrollController});

  @override
  ConsumerState<VideoLocalTab> createState() => _VideoLocalTabState();
}

class _VideoLocalTabState extends ConsumerState<VideoLocalTab>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;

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
    final videosAsync = ref.watch(deviceVideosProvider);
    final playback = ref.watch(videoPlaybackProvider);

    return videosAsync.when(
      loading: () => const _VideoLoadingState(),
      error: (e, _) => _VideoErrorState(
        error: e,
        onRetry: () => ref.invalidate(deviceVideosProvider),
      ),
      data: (videos) {
        if (videos.isEmpty) {
          return const _VideoEmptyState(message: 'No videos found on device.');
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(deviceVideosProvider);
            await ref.read(deviceVideosProvider.future);
          },
          child: CustomScrollView(
            controller: widget.externalScrollController, // ← use external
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
                        Icons.video_library_rounded,
                        color: Colors.white70,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${videos.length} Local Videos',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.78,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final video = videos[index];
                    // final isCurrent = playback.current?.id == video.id;
                    final isCurrent = playback.currentId == video.id;
                    final start = (index * 0.04).clamp(0.0, 0.5);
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
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.9,
                          end: 1.0,
                        ).animate(anim),
                        child: _VideoThumbnail(
                          video: video,
                          isCurrent: isCurrent,
                          isPlaying: isCurrent && playback.isPlaying,
                          onTap: () {
                            // Play in the pinned player above
                            ref
                                .read(videoPlaybackProvider.notifier)
                                .playLocal(video);
                          },
                        ),
                      ),
                    );
                  }, childCount: videos.length),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        );
      },
    );
  }
}

// ── Thumbnail (identical to earlier _VideoThumbnail, keep as-is) ──
class _VideoThumbnail extends StatelessWidget {
  final VideoItem video;
  final bool isCurrent;
  final bool isPlaying;
  final VoidCallback onTap;

  const _VideoThumbnail({
    required this.video,
    required this.isCurrent,
    required this.isPlaying,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: Colors.white.withValues(alpha: 0.06),
          border: Border.all(
            color: isCurrent
                ? const Color(0xFF2575fc).withOpacity(0.6)
                : Colors.white.withValues(alpha: 0.1),
            width: isCurrent ? 1.5 : 1,
          ),
          boxShadow: isCurrent
              ? [
                  BoxShadow(
                    color: const Color(0xFF2575fc).withOpacity(0.25),
                    blurRadius: 16,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _ThumbnailImage(video: video),
                  Positioned.fill(
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? const Color(0xFF2575fc).withOpacity(0.7)
                              : Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Icon(
                          isCurrent && isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                  if (video.duration != null)
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _fmt(video.duration!),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Text(
                video.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isCurrent ? const Color(0xFF6bb6ff) : Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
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

class _ThumbnailImage extends StatelessWidget {
  final VideoItem video;
  const _ThumbnailImage({required this.video});

  @override
  Widget build(BuildContext context) {
    return AssetEntityImage(
      video.entity,
      isOriginal: false,
      thumbnailSize: const ThumbnailSize.square(400),
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: Colors.white10,
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stack) => Container(
        color: Colors.white10,
        child: const Icon(Icons.broken_image_outlined, color: Colors.white38),
      ),
    );
  }
}

// ── Reusable empty / loading / error states ──
class _VideoLoadingState extends StatelessWidget {
  const _VideoLoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text(
            'Scanning device for videos...',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _VideoEmptyState extends StatelessWidget {
  final String message;
  const _VideoEmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.videocam_off_outlined,
            size: 56,
            color: Colors.white.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}

class _VideoErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const _VideoErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Could not load videos',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
