import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import '../models/video_item.dart';

class VideoPlaybackState {
  final VideoPlayerController? controller;
  final VideoItem? current;
  final String? currentId;
  final String? currentTitle;
  final bool isInitialized;
  final bool isPlaying;
  final bool isLoading;
  final bool isFullscreen;
  final bool isLocked;
  final Duration position;
  final Duration duration;
  final String? error;

  const VideoPlaybackState({
    this.controller,
    this.current,
    this.currentId,
    this.currentTitle,
    this.isInitialized = false,
    this.isPlaying = false,
    this.isLoading = false,
    this.isFullscreen = false,
    this.isLocked = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.error,
  });

  VideoPlaybackState copyWith({
    VideoPlayerController? controller,
    VideoItem? current,
    String? currentId,
    String? currentTitle,
    bool? isInitialized,
    bool? isPlaying,
    bool? isLoading,
    bool? isFullscreen,
    bool? isLocked,
    Duration? position,
    Duration? duration,
    String? error,
    bool clearError = false,
  }) {
    return VideoPlaybackState(
      controller: controller ?? this.controller,
      current: current ?? this.current,
      currentId: currentId ?? this.currentId,
      currentTitle: currentTitle ?? this.currentTitle,
      isInitialized: isInitialized ?? this.isInitialized,
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      isFullscreen: isFullscreen ?? this.isFullscreen,
      isLocked: isLocked ?? this.isLocked,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class VideoPlaybackController extends Notifier<VideoPlaybackState> {
  @override
  VideoPlaybackState build() {
    ref.onDispose(() {
      state.controller?.dispose();
    });
    return const VideoPlaybackState();
  }

  void setFullscreen(bool value) {
    state = state.copyWith(isFullscreen: value);
  }

  void toggleFullscreen() {
    state = state.copyWith(isFullscreen: !state.isFullscreen);
  }

  void setLock(bool value) {
    state = state.copyWith(isLocked: value);
  }

  void toggleLock() {
    state = state.copyWith(isLocked: !state.isLocked);
  }

  Future<void> playLocal(VideoItem video) async {
    await state.controller?.dispose();

    state = state.copyWith(
      current: video,
      currentId: video.id,
      currentTitle: video.title,
      isLoading: true,
      isInitialized: false,
      clearError: true,
    );

    try {
      final file = await video.file;
      if (file == null) throw Exception('Could not read video file');

      final controller = VideoPlayerController.file(file);
      await controller.initialize();

      controller.addListener(() {
        final v = controller.value;
        state = state.copyWith(
          isPlaying: v.isPlaying,
          position: v.position,
          duration: v.duration,
        );
      });

      await controller.play();

      state = state.copyWith(
        controller: controller,
        isInitialized: true,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> playNetwork(
    String url, {
    required String id,
    required String title,
  }) async {
    await state.controller?.dispose();

    state = state.copyWith(
      current: null,
      currentId: id,
      currentTitle: title,
      isLoading: true,
      isInitialized: false,
      clearError: true,
    );

    try {
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      await controller.initialize();

      controller.addListener(() {
        final v = controller.value;
        state = state.copyWith(
          isPlaying: v.isPlaying,
          position: v.position,
          duration: v.duration,
        );
      });

      await controller.play();

      state = state.copyWith(
        controller: controller,
        isInitialized: true,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void togglePlay() {
    final c = state.controller;
    if (c == null) return;
    if (c.value.isPlaying) {
      c.pause();
    } else {
      c.play();
    }
  }

  Future<void> seek(Duration pos) async {
    await state.controller?.seekTo(pos);
  }

  void pause() => state.controller?.pause();

  Future<void> stop() async {
    await state.controller?.pause();
    await state.controller?.dispose();
    state = const VideoPlaybackState();
  }
}

final videoPlaybackProvider =
    NotifierProvider<VideoPlaybackController, VideoPlaybackState>(
      VideoPlaybackController.new,
    );
