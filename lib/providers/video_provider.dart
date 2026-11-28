import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:v_media/models/video_item.dart';

// ─────────────────────────────────────────────
// 1. Fetch device videos
// ─────────────────────────────────────────────
final deviceVideosProvider = FutureProvider<List<VideoItem>>((ref) async {
  // Request permission
  final permission = await PhotoManager.requestPermissionExtend();
  if (!permission.isAuth && !permission.hasAccess) {
    throw Exception('Photo library permission denied');
  }

  // Get all albums (we only want the "Recent / All" one)
  final albums = await PhotoManager.getAssetPathList(
    type: RequestType.video,
    onlyAll: true, // just the "All" album, not sub-albums
    filterOption: FilterOptionGroup(
      orders: [const OrderOption(type: OrderOptionType.createDate, asc: false)],
    ),
  );

  if (albums.isEmpty) return [];

  // Load all video assets from the "All" album
  final assets = await albums.first.getAssetListPaged(
    page: 0,
    size: 500, // load up to 500; add pagination if you need more
  );

  final videos = await Future.wait(assets.map((a) => VideoItem.fromAsset(a)));
  return videos;
});

// ─────────────────────────────────────────────
// 2. Playback controller
// ─────────────────────────────────────────────
class VideoPlaybackState {
  final VideoItem? current;
  final bool isPlaying;
  final Duration position;
  final Duration? duration;
  final String? error;
  final bool isLoading;

  const VideoPlaybackState({
    this.current,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration,
    this.error,
    this.isLoading = false,
  });

  VideoPlaybackState copyWith({
    VideoItem? current,
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    String? error,
    bool? isLoading,
    bool clearError = false,
  }) {
    return VideoPlaybackState(
      current: current ?? this.current,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      error: clearError ? null : (error ?? this.error),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

final vidPlaybackProvider =
    NotifierProvider<VideoPlaybackController, VideoPlaybackState>(
      VideoPlaybackController.new,
    );

class VideoPlaybackController extends Notifier<VideoPlaybackState> {
  @override
  VideoPlaybackState build() => const VideoPlaybackState();

  Future<void> select(VideoItem video) async {
    state = state.copyWith(current: video, isLoading: true, clearError: true);
    // The actual player init happens in the UI widget that owns
    // the VideoPlayerController. We just track metadata here.
    state = state.copyWith(isLoading: false);
  }

  void setPlaying(bool playing) {
    state = state.copyWith(isPlaying: playing);
  }

  void setPosition(Duration pos) {
    state = state.copyWith(position: pos);
  }

  void setDuration(Duration dur) {
    state = state.copyWith(duration: dur);
  }

  void setError(String msg) {
    state = state.copyWith(error: msg, isLoading: false);
  }
}
