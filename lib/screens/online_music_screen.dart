import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:v_media/providers/online_playback_provider.dart';
import '../../models/track.dart';

class OnlineMusicTab extends ConsumerStatefulWidget {
  final ScrollController? externalScrollController;
  const OnlineMusicTab({super.key, this.externalScrollController});

  @override
  ConsumerState<OnlineMusicTab> createState() => _OnlineMusicTabState();
}

class _OnlineMusicTabState extends ConsumerState<OnlineMusicTab>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;

  // Hard-coded demo tracks — swap for a FutureProvider later
  final List<Track> _tracks = [
    Track(
      id: 'online_1',
      title: 'SoundHelix Song 1',
      artist: 'T. Schürger',
      uri: Uri.parse(
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
      ),
      isOnline: true,
    ),
    Track(
      id: 'online_2',
      title: 'SoundHelix Song 2',
      artist: 'T. Schürger',
      uri: Uri.parse(
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
      ),
      isOnline: true,
    ),
    Track(
      id: 'online_3',
      title: 'SoundHelix Song 3',
      artist: 'T. Schürger',
      uri: Uri.parse(
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
      ),
      isOnline: true,
    ),
    Track(
      id: 'online_4',
      title: 'SoundHelix Song 4',
      artist: 'T. Schürger',
      uri: Uri.parse(
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
      ),
      isOnline: true,
    ),
    Track(
      id: 'online_5',
      title: 'SoundHelix Song 5',
      artist: 'T. Schürger',
      uri: Uri.parse(
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-5.mp3',
      ),
      isOnline: true,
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
    final state = ref.watch(playbackControllerProvider);

    return CustomScrollView(
      controller: widget.externalScrollController,
      physics: const ClampingScrollPhysics(),
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: 6)),

        // Header row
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
                  '${_tracks.length} Online Tracks',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Track list with staggered entrance
        SliverList.builder(
          itemCount: _tracks.length,
          itemBuilder: (context, index) {
            final track = _tracks[index];
            final isCurrent = state.currentTrackId == track.id;
            final isBuffering =
                isCurrent && (state.isLoading || state.isBuffering);

            final start = (index * 0.06).clamp(0.0, 0.6);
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
                child: _OnlineTrackTile(
                  track: track,
                  isCurrent: isCurrent,
                  isPlaying: isCurrent && state.isPlaying,
                  isBuffering: isBuffering,
                  onTap: () {
                    ref
                        .read(playbackControllerProvider.notifier)
                        .setQueueAndPlay(_tracks, index);
                  },
                ),
              ),
            );
          },
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }
}

class _OnlineTrackTile extends StatefulWidget {
  final Track track;
  final bool isCurrent;
  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback onTap;

  const _OnlineTrackTile({
    required this.track,
    required this.isCurrent,
    required this.isPlaying,
    required this.isBuffering,
    required this.onTap,
  });

  @override
  State<_OnlineTrackTile> createState() => _OnlineTrackTileState();
}

class _OnlineTrackTileState extends State<_OnlineTrackTile>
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
  void didUpdateWidget(covariant _OnlineTrackTile old) {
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
        boxShadow: widget.isCurrent
            ? [
                BoxShadow(
                  color: const Color(0xFF2575fc).withValues(alpha: 0.2),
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
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                // ── Artwork ──
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: widget.track.artworkUrl == null
                        ? _artFallback()
                        : Image.network(
                            widget.track.artworkUrl!,
                            fit: BoxFit.cover,
                            loadingBuilder: (_, c, p) =>
                                p == null ? c : _artFallback(),
                            errorBuilder: (_, _, _) => _artFallback(),
                          ),
                  ),
                ),
                const SizedBox(width: 12),

                // ── Info ──
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.track.title,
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
                            Icons.public,
                            size: 12,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              widget.track.artist ?? 'Unknown Artist',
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

                // ── Right indicator ──
                if (widget.isBuffering)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Color(0xFF6bb6ff)),
                    ),
                  )
                else if (widget.isCurrent)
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

  Widget _artFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF533483), Color(0xFF0f3460)],
        ),
      ),
      child: const Icon(Icons.music_note, color: Colors.white54),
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
