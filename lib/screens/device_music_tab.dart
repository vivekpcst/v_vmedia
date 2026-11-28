import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'package:v_media/providers/online_playback_provider.dart';
import '../../models/track.dart';
import '../../providers/device_media_provider.dart';

class DeviceMusicTab extends ConsumerStatefulWidget {
  final ScrollController? externalScrollController;
  const DeviceMusicTab({super.key, this.externalScrollController});

  @override
  ConsumerState<DeviceMusicTab> createState() => _DeviceMusicTabState();
}

class _DeviceMusicTabState extends ConsumerState<DeviceMusicTab>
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
    final songsAsync = ref.watch(deviceSongsProvider);
    final state = ref.watch(playbackControllerProvider);

    return songsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) =>
          Center(child: Text('Error: $e', textAlign: TextAlign.center)),
      data: (songs) {
        if (songs.isEmpty) {
          return const Center(child: Text('No songs found on device.'));
        }

        return CustomScrollView(
          controller: widget.externalScrollController,
          physics: const ClampingScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 6)),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.phone_android_rounded,
                      color: Colors.white70,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${songs.length} Device Tracks',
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
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final song = songs[index];
                // final isCurrent = state.currentSongId == song.id;
                final isCurrent = state.currentTrackId == 'local_${song.id}';

                final start = (index * 0.05).clamp(0.0, 0.6);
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
                    child: _DeviceTrackTile(
                      song: song,
                      isCurrent: isCurrent,
                      isPlaying: isCurrent && state.isPlaying,
                      onTap: () {
                        // Convert to Track list so the shared queue works
                        final tracks = songs.map((s) => s.toTrack()).toList();
                        ref
                            .read(playbackControllerProvider.notifier)
                            .setQueueAndPlay(tracks, index);
                      },
                    ),
                  ),
                );
              },
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        );
      },
    );
  }
}

// ── Device track tile (reuse your existing style, keep it here) ──
class _DeviceTrackTile extends StatefulWidget {
  final SongModel song;
  final bool isCurrent;
  final bool isPlaying;
  final VoidCallback onTap;

  const _DeviceTrackTile({
    required this.song,
    required this.isCurrent,
    required this.isPlaying,
    required this.onTap,
  });

  @override
  State<_DeviceTrackTile> createState() => _DeviceTrackTileState();
}

class _DeviceTrackTileState extends State<_DeviceTrackTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _eq;

  @override
  void initState() {
    super.initState();
    _eq = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    if (widget.isPlaying) _eq.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _DeviceTrackTile old) {
    super.didUpdateWidget(old);
    if (widget.isPlaying && !_eq.isAnimating) {
      _eq.repeat(reverse: true);
    } else if (!widget.isPlaying && _eq.isAnimating) {
      _eq.stop();
    }
  }

  @override
  void dispose() {
    _eq.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: widget.isCurrent
            ? LinearGradient(
                colors: [
                  const Color(0xFF2575fc).withValues(alpha: 0.25),
                  const Color(0xFF6a11cb).withValues(alpha: 0.15),
                ],
              )
            : null,
        border: widget.isCurrent
            ? Border.all(color: const Color(0xFF2575fc).withValues(alpha: 0.45))
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: QueryArtworkWidget(
                      id: widget.song.id,
                      type: ArtworkType.AUDIO,
                      artworkFit: BoxFit.cover,
                      nullArtworkWidget: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF533483), Color(0xFF0f3460)],
                          ),
                        ),
                        child: const Icon(
                          Icons.music_note,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: widget.isCurrent
                              ? const Color(0xFF6bb6ff)
                              : Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.phone_android_rounded,
                            size: 12,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              widget.song.artist ?? 'Unknown Artist',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (widget.isCurrent)
                  AnimatedBuilder(
                    animation: _eq,
                    builder: (_, _) => _Equalizer(
                      progress: _eq.value,
                      isPlaying: widget.isPlaying,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Equalizer extends StatelessWidget {
  final double progress;
  final bool isPlaying;

  const _Equalizer({required this.progress, required this.isPlaying});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      height: 24,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(3, (i) {
          final offset = i * 0.33;
          final t = (progress + offset) % 1.0;
          final h = isPlaying ? (0.3 + (t < 0.5 ? t : 1 - t) * 0.7) * 20 : 6.0;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 3,
            height: h,
            decoration: BoxDecoration(
              color: const Color(0xFF6bb6ff),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      ),
    );
  }
}
