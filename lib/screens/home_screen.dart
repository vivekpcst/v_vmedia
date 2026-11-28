import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:v_media/providers/video_playback_provider.dart';
import 'package:v_media/screens/device_music_tab.dart';
import 'package:v_media/screens/online_music_screen.dart';
import 'package:v_media/screens/video_local_tab.dart';
import 'package:v_media/screens/video_remote_tab.dart';
import 'package:v_media/widgets/inline_video_player.dart' hide lerpDouble;
import 'package:v_media/widgets/stable_draggable_sheet.dart';
import '../providers/playback_provider.dart';
import '../widgets/animated_bg.dart';
import '../widgets/player_controls_widget.dart';
import '../widgets/segmented_tab.dart';

enum MediaSection { audio, video }

enum MediaSource { local, remote }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  // Section (Audio / Video)
  MediaSection _section = MediaSection.audio;
  // Source within section (Local / Remote)
  MediaSource _audioSource = MediaSource.local;
  MediaSource _videoSource = MediaSource.local;

  // Two independent sheet controllers — one per section
  final _audioSheetController = DraggableScrollableController();
  final _videoSheetController = DraggableScrollableController();
  double _audioSheetSize = 0.45;
  double _videoSheetSize = 0.55;

  @override
  void initState() {
    super.initState();
    _audioSheetController.addListener(_onAudioSheetChanged);
    _videoSheetController.addListener(_onVideoSheetChanged);
  }

  void _onVideoSheetChanged() {
    if (!_videoSheetController.isAttached) return;
    final size = _videoSheetController.size;
    if ((size - _videoSheetSize).abs() > 0.005) {
      setState(() => _videoSheetSize = size);
    }
  }

  void _onAudioSheetChanged() {
    if (!_audioSheetController.isAttached) return;
    final size = _audioSheetController.size;
    if ((size - _audioSheetSize).abs() > 0.005) {
      setState(() => _audioSheetSize = size);
    }
  }

  @override
  void dispose() {
    _audioSheetController.removeListener(_onAudioSheetChanged);
    _videoSheetController.removeListener(_onVideoSheetChanged);
    _audioSheetController.dispose();
    _videoSheetController.dispose();
    super.dispose();
  }

  bool get _isAudio => _section == MediaSection.audio;

  void _onSectionChanged(int index) {
    final newSection = index == 0 ? MediaSection.audio : MediaSection.video;

    // Pause video when leaving video → audio
    if (_section == MediaSection.video && newSection == MediaSection.audio) {
      ref.read(videoPlaybackProvider.notifier).stop();
    }

    // Pause audio when leaving audio → video
    if (_section == MediaSection.audio && newSection == MediaSection.video) {
      ref.read(playbackControllerProvider.notifier).pause();
    }

    setState(() {
      _section = newSection;
    });
  }

  void _onSourceChanged(int index) {
    final source = index == 0 ? MediaSource.local : MediaSource.remote;
    setState(() {
      if (_isAudio) {
        _audioSource = source;
      } else {
        _videoSource = source;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final playback = ref.watch(playbackControllerProvider);
    final audioProgress = ((_audioSheetSize - 0.45) / 0.55).clamp(0.0, 1.0);

    final currentSource = _isAudio ? _audioSource : _videoSource;
    final sourceIndex = currentSource == MediaSource.local ? 0 : 1;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 20,
        title: const Text(
          'V-Media',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: SegmentedTab(
            items: const [
              SegmentedTabItem(icon: Icons.music_note_rounded, label: 'Audio'),
              SegmentedTabItem(
                icon: Icons.movie_creation_outlined,
                label: 'Video',
              ),
            ],
            selectedIndex: _isAudio ? 0 : 1,
            onChanged: _onSectionChanged,
          ),
        ),
      ),
      body: Stack(
        children: [
          // ── Animated background (reacts to both audio & video) ──
          AnimatedBackground(isPlaying: playback.isPlaying),

          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: Container(color: Colors.black.withValues(alpha: 0.3)),
          ),

          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 6),

                // ── Audio player (only in Audio mode) ──
                if (_isAudio)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: (_) {},
                    onVerticalDragUpdate: (_) {},
                    onVerticalDragEnd: (_) {},
                    child: Material(
                      color: Colors.transparent,
                      child: PlayerControlsWidget(sheetProgress: audioProgress),
                    ),
                  ),

                // ── Video player (only in Video mode) ──
                if (!_isAudio)
                  SizedBox(
                    height: lerpDouble(240, 80, _videoSheetSize)!,
                    child: InlineVideoPlayer(
                      sheetProgress: _videoSheetSize,
                      onTogglePiP: () {
                        // await PipFlutter.enterPip(16 / 9);
                        _videoSheetController.animateTo(
                          0.20, // collapse to minimum
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                        );
                      },
                    ),
                  ),

                // InlineVideoPlayer(sheetProgress: _videoSheetSize),
                const SizedBox(height: 6),

                // ── Local/Remote toggle ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SegmentedTab(
                    items: const [
                      SegmentedTabItem(
                        icon: Icons.phone_android_rounded,
                        label: 'Local',
                      ),
                      SegmentedTabItem(
                        icon: Icons.cloud_queue_rounded,
                        label: 'Remote',
                      ),
                    ],
                    selectedIndex: sourceIndex,
                    onChanged: _onSourceChanged,
                    margin: EdgeInsets.zero,
                  ),
                ),

                const SizedBox(height: 8),

                // ── Content (sheet for audio, sheet for video) ──
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.04, 0),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: _isAudio
                        ? _buildAudioContent()
                        : _buildVideoContent(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // AUDIO section — wrapped in draggable sheet
  // ─────────────────────────────────────────────
  Widget _buildAudioContent() {
    return ClipRect(
      child: StableDraggableSheet(
        onSizeChanged: (size) {
          if ((size - _audioSheetSize).abs() > 0.005) {
            setState(() => _audioSheetSize = size);
          }
          return null;
        },
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
              ),
            ),
            child: Column(
              children: [
                // Drag handle
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  // The switcher is INSIDE the sheet now,
                  // and it wraps only the list content.
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    transitionBuilder: (child, anim) =>
                        FadeTransition(opacity: anim, child: child),
                    child: _audioSource == MediaSource.local
                        ? DeviceMusicTab(
                            key: const ValueKey('audio_local'),
                            externalScrollController: scrollController,
                          )
                        : OnlineMusicTab(
                            key: const ValueKey('audio_remote'),
                            externalScrollController: scrollController,
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ─────────────────────────────────────────────
  // VIDEO section — plain list/grid (no sheet)
  // ─────────────────────────────────────────────
  Widget _buildVideoContent() {
    return ClipRect(
      child: DraggableScrollableSheet(
        controller: _videoSheetController,
        initialChildSize: 0.55,
        minChildSize: 0.30,
        maxChildSize: 1.0,
        snap: true,
        snapSizes: const [0.55, 0.75, 1.0],
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.55),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border(
                top: BorderSide(color: Colors.white.withOpacity(0.15)),
              ),
            ),
            child: Column(
              children: [
                // Drag handle
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    transitionBuilder: (child, anim) =>
                        FadeTransition(opacity: anim, child: child),
                    child: _videoSource == MediaSource.local
                        ? VideoLocalTab(
                            key: const ValueKey('video_local'),
                            externalScrollController: scrollController,
                          )
                        : VideoRemoteTab(
                            key: const ValueKey('video_remote'),
                            externalScrollController: scrollController,
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
