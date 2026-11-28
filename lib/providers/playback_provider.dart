import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';

// ─────────────────────────────────────────────
// Repeat mode enum
// ─────────────────────────────────────────────
enum RepeatMode { off, all, one }

// ─────────────────────────────────────────────
// Playback state
// ─────────────────────────────────────────────
class PlaybackState {
  final bool isPlaying;
  final Duration position;
  final Duration? duration;
  final String? currentTitle;
  final String? currentArtist;
  final bool isLoading;
  final int? currentSongId;

  // NEW fields for queue control
  final List<SongModel> queue;
  final int currentIndex;
  final bool isShuffled;
  final RepeatMode repeatMode;
  final List<int> shuffledOrder; // indexes into `queue` in shuffle order

  const PlaybackState({
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration,
    this.currentTitle,
    this.currentArtist,
    this.isLoading = false,
    this.currentSongId,
    this.queue = const [],
    this.currentIndex = -1,
    this.isShuffled = false,
    this.repeatMode = RepeatMode.off,
    this.shuffledOrder = const [],
  });

  PlaybackState copyWith({
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    String? currentTitle,
    String? currentArtist,
    bool? isLoading,
    int? currentSongId,
    List<SongModel>? queue,
    int? currentIndex,
    bool? isShuffled,
    RepeatMode? repeatMode,
    List<int>? shuffledOrder,
  }) {
    return PlaybackState(
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      currentTitle: currentTitle ?? this.currentTitle,
      currentArtist: currentArtist ?? this.currentArtist,
      isLoading: isLoading ?? this.isLoading,
      currentSongId: currentSongId ?? this.currentSongId,
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isShuffled: isShuffled ?? this.isShuffled,
      repeatMode: repeatMode ?? this.repeatMode,
      shuffledOrder: shuffledOrder ?? this.shuffledOrder,
    );
  }
}

// ─────────────────────────────────────────────
// Controller
// ─────────────────────────────────────────────
class PlaybackController extends Notifier<PlaybackState> {
  late final AudioPlayer _audioPlayer;

  @override
  PlaybackState build() {
    _audioPlayer = AudioPlayer();

    final sub = _audioPlayer.playerStateStream.listen((event) {
      state = state.copyWith(isPlaying: event.playing);

      // Auto-advance when a track finishes
      if (event.processingState == ProcessingState.completed) {
        _onSongComplete();
      }
    });

    final posSub = _audioPlayer.positionStream.listen((pos) {
      state = state.copyWith(position: pos);
    });

    final durSub = _audioPlayer.durationStream.listen((dur) {
      state = state.copyWith(duration: dur);
    });

    ref.onDispose(() {
      sub.cancel();
      posSub.cancel();
      durSub.cancel();
      _audioPlayer.dispose();
    });

    return const PlaybackState();
  }

  // ─────────────────────────────────────────────
  // Set queue + play a specific index (called from list tap)
  // ─────────────────────────────────────────────
  Future<void> setQueueAndPlay(List<SongModel> songs, int index) async {
    if (index < 0 || index >= songs.length) return;

    // Build a fresh shuffle order starting with the tapped song
    final newOrder = _generateShuffledOrder(songs.length, index);

    state = state.copyWith(
      queue: songs,
      currentIndex: index,
      shuffledOrder: newOrder,
    );

    final song = songs[index];
    await playUrl(
      song.uri ?? "",
      title: song.title,
      artist: song.artist,
      currentSongId: song.id,
    );
  }

  // ─────────────────────────────────────────────
  // Original playUrl (still works standalone)
  // ─────────────────────────────────────────────
  Future<void> playUrl(
    String url, {
    String? title,
    String? artist,
    int? currentSongId,
  }) async {
    state = state.copyWith(
      isLoading: true,
      currentTitle: title,
      currentArtist: artist,
      currentSongId: currentSongId,
    );
    try {
      await _audioPlayer.setUrl(url);
      // Respect the current repeat mode on the player
      _applyRepeatModeToPlayer(state.repeatMode);
      _audioPlayer.play();
    } catch (e) {
      debugPrint('Error playing audio: $e');
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  void pause() => _audioPlayer.pause();
  void resume() => _audioPlayer.play();
  Future<void> seek(Duration position) => _audioPlayer.seek(position);

  // ─────────────────────────────────────────────
  // NEXT
  // ─────────────────────────────────────────────
  Future<void> next() async {
    if (state.queue.isEmpty) return;

    if (state.isShuffled) {
      final pos = _shuffledPosition;
      final nextPos = pos + 1;

      if (nextPos >= state.shuffledOrder.length) {
        // End of shuffle
        if (state.repeatMode == RepeatMode.all) {
          _reshuffleAndPlay(0);
        }
        return;
      }
      final nextIndex = state.shuffledOrder[nextPos];
      await _playAtIndex(nextIndex);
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

  // ─────────────────────────────────────────────
  // PREVIOUS
  // ─────────────────────────────────────────────
  Future<void> previous() async {
    if (state.queue.isEmpty) return;

    // Standard UX: restart song if we're past 3 seconds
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
      final prevIndex = state.shuffledOrder[pos - 1];
      await _playAtIndex(prevIndex);
    } else {
      final prevIndex = state.currentIndex - 1;
      if (prevIndex < 0) {
        await seek(Duration.zero);
        return;
      }
      await _playAtIndex(prevIndex);
    }
  }

  // ─────────────────────────────────────────────
  // SHUFFLE TOGGLE
  // ─────────────────────────────────────────────
  void toggleShuffle() {
    final newShuffled = !state.isShuffled;

    if (newShuffled) {
      final newOrder = _generateShuffledOrder(
        state.queue.length,
        state.currentIndex < 0 ? 0 : state.currentIndex,
      );
      state = state.copyWith(isShuffled: true, shuffledOrder: newOrder);
    } else {
      state = state.copyWith(isShuffled: false);
    }
  }

  // ─────────────────────────────────────────────
  // REPEAT CYCLE: off → all → one → off
  // ─────────────────────────────────────────────
  void cycleRepeatMode() {
    RepeatMode next;
    switch (state.repeatMode) {
      case RepeatMode.off:
        next = RepeatMode.all;
        break;
      case RepeatMode.all:
        next = RepeatMode.one;
        break;
      case RepeatMode.one:
        next = RepeatMode.off;
        break;
    }
    state = state.copyWith(repeatMode: next);
    _applyRepeatModeToPlayer(next);
  }

  // ─────────────────────────────────────────────
  // PRIVATE HELPERS
  // ─────────────────────────────────────────────

  /// Position within the shuffled order for the current song.
  int get _shuffledPosition {
    if (state.shuffledOrder.isEmpty) return 0;
    final idx = state.shuffledOrder.indexOf(state.currentIndex);
    return idx < 0 ? 0 : idx;
  }

  /// Build shuffle order with `startIndex` first, rest randomized.
  List<int> _generateShuffledOrder(int length, int startIndex) {
    if (length == 0) return [];
    final rest = List<int>.generate(length, (i) => i)..remove(startIndex);
    rest.shuffle(Random());
    return [startIndex, ...rest];
  }

  Future<void> _playAtIndex(int index) async {
    if (index < 0 || index >= state.queue.length) return;
    final song = state.queue[index];
    state = state.copyWith(currentIndex: index);
    await playUrl(
      song.uri ?? "",
      title: song.title,
      artist: song.artist,
      currentSongId: song.id,
    );
  }

  void _reshuffleAndPlay(int startIndex) {
    final newOrder = _generateShuffledOrder(state.queue.length, startIndex);
    state = state.copyWith(shuffledOrder: newOrder);
    _playAtIndex(startIndex);
  }

  void _applyRepeatModeToPlayer(RepeatMode mode) {
    switch (mode) {
      case RepeatMode.off:
        _audioPlayer.setLoopMode(LoopMode.off);
        break;
      case RepeatMode.all:
        _audioPlayer.setLoopMode(LoopMode.all);
        break;
      case RepeatMode.one:
        _audioPlayer.setLoopMode(LoopMode.one);
        break;
    }
  }

  /// Called when the current song finishes naturally.
  void _onSongComplete() {
    // Repeat one is handled by the player's LoopMode.one,
    // but as a safety net:
    if (state.repeatMode == RepeatMode.one) {
      _audioPlayer.seek(Duration.zero);
      _audioPlayer.play();
      return;
    }
    // Otherwise advance to next (which handles repeat.all internally)
    next();
  }
}

// ─────────────────────────────────────────────
// Provider
// ─────────────────────────────────────────────
final playbackControllerProvider =
    NotifierProvider<PlaybackController, PlaybackState>(() {
      return PlaybackController();
    });
