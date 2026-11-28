import 'package:on_audio_query_pluse/on_audio_query.dart';

class Track {
  final String id;
  final String title;
  final String? artist;
  final String? artworkUrl;
  final Uri uri;
  final bool isOnline;
  final Map<String, String>? headers;
  final Duration? duration;

  const Track({
    required this.id,
    required this.title,
    required this.uri,
    this.artist,
    this.artworkUrl,
    this.isOnline = false,
    this.headers,
    this.duration,
  });

  Track copyWith({
    String? id,
    String? title,
    String? artist,
    String? artworkUrl,
    Uri? uri,
    bool? isOnline,
    Map<String, String>? headers,
    Duration? duration,
  }) {
    return Track(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      uri: uri ?? this.uri,
      isOnline: isOnline ?? this.isOnline,
      headers: headers ?? this.headers,
      duration: duration ?? this.duration,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Track && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

extension SongModelX on SongModel {
  Track toTrack() => Track(
    id: 'local_$id',
    title: title,
    artist: artist,
    uri: Uri.parse(uri ?? ''),
    isOnline: false,
    duration: duration != null ? Duration(milliseconds: duration!) : null,
  );
}
