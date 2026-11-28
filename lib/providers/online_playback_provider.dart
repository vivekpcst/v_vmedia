import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../models/track.dart';
import 'cache_providers.dart';

enum RepeatMode { off, all, one }

enum PlayerError { none, network, unsupported, unknown }

class PlaybackState {
  final bool isPlaying;
  final bool isLoading;
  final bool isBuffering;
  final Duration position;
  final Duration? duration;

  final String? currentTitle;
  final String? currentArtist;
  final int? currentSongId;
  final String? currentTrackId;

  // Download-specific
  final bool isDownloading;
  final double downloadProgress; // 0..1 (0 when unknown)

  // Queue
  final List<Track> queue;
  final int currentIndex;
  final bool isShuffled;
  final RepeatMode repeatMode;
  final List<int> shuffledOrder;

  // Error
  final PlayerError error;
  final String? errorMessage;

  const PlaybackState({
    this.isPlaying = false,
    this.isLoading = false,
    this.isBuffering = false,
    this.position = Duration.zero,
    this.duration,
    this.currentTitle,
    this.currentArtist,
    this.currentSongId,
    this.currentTrackId,
    this.isDownloading = false,
    this.downloadProgress = 0.0,
    this.queue = const [],
    this.currentIndex = -1,
    this.isShuffled = false,
    this.repeatMode = RepeatMode.off,
    this.shuffledOrder = const [],
    this.error = PlayerError.none,
    this.errorMessage,
  });

  PlaybackState copyWith({
    bool? isPlaying,
    bool? isLoading,
    bool? isBuffering,
    Duration? position,
    Duration? duration,
    String? currentTitle,
    String? currentArtist,
    int? currentSongId,
    String? currentTrackId,
    bool? isDownloading,
    double? downloadProgress,
    List<Track>? queue,
    int? currentIndex,
    bool? isShuffled,
    RepeatMode? repeatMode,
    List<int>? shuffledOrder,
    PlayerError? error,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PlaybackState(
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      isBuffering: isBuffering ?? this.isBuffering,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      currentTitle: currentTitle ?? this.currentTitle,
      currentArtist: currentArtist ?? this.currentArtist,
      currentSongId: currentSongId ?? this.currentSongId,
      currentTrackId: currentTrackId ?? this.currentTrackId,
      isDownloading: isDownloading ?? this.isDownloading,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isShuffled: isShuffled ?? this.isShuffled,
      repeatMode: repeatMode ?? this.repeatMode,
      shuffledOrder: shuffledOrder ?? this.shuffledOrder,
      error: clearError ? PlayerError.none : (error ?? this.error),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class PlaybackController extends Notifier<PlaybackState> {
  late final AudioPlayer _audioPlayer;
  StreamSubscription? _playerSub;
  StreamSubscription? _posSub;
  StreamSubscription? _durSub;
  StreamSubscription? _errSub;

  @override
  PlaybackState build() {
    _audioPlayer = AudioPlayer();

    _playerSub = _audioPlayer.playerStateStream.listen((event) {
      state = state.copyWith(
        isPlaying: event.playing,
        isBuffering:
            event.processingState == ProcessingState.loading ||
            event.processingState == ProcessingState.buffering,
      );
      if (event.processingState == ProcessingState.completed) {
        _onSongComplete();
      }
    });

    _posSub = _audioPlayer.positionStream.listen((pos) {
      state = state.copyWith(position: pos);
    });

    _durSub = _audioPlayer.durationStream.listen((dur) {
      state = state.copyWith(duration: dur);
    });

    _errSub = _audioPlayer.playbackEventStream.listen(
      (_) {},
      onError: (Object e, StackTrace st) {
        state = state.copyWith(
          error: _classifyError(e),
          errorMessage: e.toString(),
          isLoading: false,
          isBuffering: false,
        );
      },
    );

    ref.onDispose(() {
      _playerSub?.cancel();
      _posSub?.cancel();
      _durSub?.cancel();
      _errSub?.cancel();
      _audioPlayer.dispose();
    });

    return const PlaybackState();
  }

  // ─────────────────────────────────────────────
  // Public API
  // ─────────────────────────────────────────────

  Future<void> setQueueAndPlay(List<Track> tracks, int index) async {
    if (index < 0 || index >= tracks.length) return;

    final order = _generateShuffledOrder(tracks.length, index);

    state = state.copyWith(
      queue: tracks,
      currentIndex: index,
      shuffledOrder: order,
      clearError: true,
    );

    await _playTrack(tracks[index]);
  }

  Future<void> playTrack(Track track) => _playTrack(track);

  void pause() => _audioPlayer.pause();
  void resume() => _audioPlayer.play();
  Future<void> seek(Duration position) => _audioPlayer.seek(position);

  void clearError() => state = state.copyWith(clearError: true);

  // ─────────────────────────────────────────────
  // NEXT / PREVIOUS
  // ─────────────────────────────────────────────
  Future<void> next() async {
    if (state.queue.isEmpty) return;

    if (state.isShuffled) {
      final pos = _shuffledPosition;
      final nextPos = pos + 1;
      if (nextPos >= state.shuffledOrder.length) {
        if (state.repeatMode == RepeatMode.all) {
          _reshuffleAndPlay(0);
        }
        return;
      }
      await _playAtIndex(state.shuffledOrder[nextPos]);
    } else {
      final nextIndex = state.currentIndex + 1;
      if (nextIndex >= state.queue.length) {
        if (state.repeatMode == RepeatMode.all) {
          await _playAtIndex(0);
        }
        return;
      }
      await _playAtIndex(nextIndex);
    }
  }

  Future<void> previous() async {
    if (state.queue.isEmpty) return;

    if (state.position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }

    if (state.isShuffled) {
      final pos = _shuffledPosition;
      if (pos <= 0) {
        await seek(Duration.zero);
        return;
      }
      await _playAtIndex(state.shuffledOrder[pos - 1]);
    } else {
      final prev = state.currentIndex - 1;
      if (prev < 0) {
        await seek(Duration.zero);
        return;
      }
      await _playAtIndex(prev);
    }
  }

  // ─────────────────────────────────────────────
  // SHUFFLE / REPEAT
  // ─────────────────────────────────────────────
  void toggleShuffle() {
    final on = !state.isShuffled;
    if (on) {
      final order = _generateShuffledOrder(
        state.queue.length,
        state.currentIndex < 0 ? 0 : state.currentIndex,
      );
      state = state.copyWith(isShuffled: true, shuffledOrder: order);
    } else {
      state = state.copyWith(isShuffled: false);
    }
  }

  void cycleRepeatMode() {
    final next = switch (state.repeatMode) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };
    state = state.copyWith(repeatMode: next);
    _applyRepeatModeToPlayer(next);
  }

  // ─────────────────────────────────────────────
  // INTERNALS
  // ─────────────────────────────────────────────

  Future<void> _playAtIndex(int index) async {
    if (index < 0 || index >= state.queue.length) return;
    state = state.copyWith(currentIndex: index);
    await _playTrack(state.queue[index]);
  }

  Future<void> _playTrack(Track track) async {
    state = state.copyWith(
      isLoading: true,
      isBuffering: false,
      isDownloading: false,
      downloadProgress: 0,
      currentTitle: track.title,
      currentArtist: track.artist,
      currentTrackId: track.id,
      currentSongId: track.isOnline ? null : _localId(track.id),
      clearError: true,
    );

    try {
      if (track.isOnline) {
        await _playOnline(track);
      } else {
        await _playLocal(track);
      }
    } catch (e) {
      debugPrint('Playback failed: $e');
      state = state.copyWith(
        error: _classifyError(e),
        errorMessage: e.toString(),
        isLoading: false,
        isBuffering: false,
        isDownloading: false,
      );
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> _playLocal(Track track) async {
    await _audioPlayer.setAudioSource(
      AudioSource.uri(
        track.uri,
        tag: MediaItem(
          id: track.id,
          title: track.title,
          artist: track.artist ?? 'Unknown Artist',
          artUri: track.artworkUrl != null
              ? Uri.tryParse(track.artworkUrl!)
              : null,
        ),
      ),
    );
    _applyRepeatModeToPlayer(state.repeatMode);
    _audioPlayer.play();
  }

  Future<void> _playOnline(Track track) async {
    final repo = ref.read(cacheRepositoryProvider);

    // Mark as downloading so UI can show progress
    state = state.copyWith(isDownloading: true, downloadProgress: 0);

    // 1. Try to get a local file (cache hit OR retried download).
    final result = await repo.getLocalFile(
      track.uri.toString(),
      headers: track.headers,
      onProgress: (received, total) {
        if (total != null && total > 0) {
          state = state.copyWith(downloadProgress: received / total);
        }
      },
      onRetry: (attempt, err, next) {
        debugPrint(
          '[Retry $attempt] ${track.title}: $err — next in ${next.inMilliseconds}ms',
        );
      },
    );

    // 2. Play the local file.
    await _audioPlayer.setAudioSource(
      AudioSource.uri(
        Uri.file(result.file.path),
        tag: MediaItem(
          id: track.id,
          title: track.title,
          artist: track.artist ?? 'Unknown Artist',
          album: 'V-Media', // Optional
          artUri: track.artworkUrl != null
              ? Uri.tryParse(track.artworkUrl!)
              : null,
        ),
        // tag: MediaItem(
        //   id: track.id,
        //   title: track.title,
        //   artist: track.artist ?? 'Unknown',
        //   artUri: track.artworkUrl != null
        //       ? Uri.tryParse(track.artworkUrl!)
        //       : null,
        // ),
      ),
    );
    _applyRepeatModeToPlayer(state.repeatMode);
    _audioPlayer.play();

    state = state.copyWith(isDownloading: false, downloadProgress: 1.0);
  }

  int? _localId(String trackId) {
    // Track IDs for local files are "local_123" → 123
    if (trackId.startsWith('local_')) {
      return int.tryParse(trackId.substring(6));
    }
    return null;
  }

  int get _shuffledPosition {
    if (state.shuffledOrder.isEmpty) return 0;
    final idx = state.shuffledOrder.indexOf(state.currentIndex);
    return idx < 0 ? 0 : idx;
  }

  List<int> _generateShuffledOrder(int length, int start) {
    if (length == 0) return [];
    final rest = List<int>.generate(length, (i) => i)..remove(start);
    rest.shuffle();
    return [start, ...rest];
  }

  void _reshuffleAndPlay(int startIndex) {
    final order = _generateShuffledOrder(state.queue.length, startIndex);
    state = state.copyWith(shuffledOrder: order);
    _playAtIndex(startIndex);
  }

  void _applyRepeatModeToPlayer(RepeatMode mode) {
    switch (mode) {
      case RepeatMode.off:
        _audioPlayer.setLoopMode(LoopMode.off);
      case RepeatMode.all:
        _audioPlayer.setLoopMode(LoopMode.all);
      case RepeatMode.one:
        _audioPlayer.setLoopMode(LoopMode.one);
    }
  }

  void _onSongComplete() {
    if (state.repeatMode == RepeatMode.one) {
      _audioPlayer.seek(Duration.zero);
      _audioPlayer.play();
      return;
    }
    next();
  }

  PlayerError _classifyError(Object e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('socket') ||
        msg.contains('network') ||
        msg.contains('connection') ||
        msg.contains('host') ||
        msg.contains('internet')) {
      return PlayerError.network;
    }
    if (msg.contains('unsupported') ||
        msg.contains('format') ||
        msg.contains('codec')) {
      return PlayerError.unsupported;
    }
    return PlayerError.unknown;
  }
}

final playbackControllerProvider =
    NotifierProvider<PlaybackController, PlaybackState>(PlaybackController.new);
