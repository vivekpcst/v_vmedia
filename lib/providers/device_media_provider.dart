import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';

final deviceSongsProvider = FutureProvider<List<SongModel>>((ref) async {
  final audioQuery = OnAudioQuery();

  final bool hasPermission = await audioQuery.checkAndRequest(
    retryRequest: true,
  );

  if (!hasPermission) {
    throw Exception('Permission to access the music library was denied.');
  }
  List<SongModel> songs;
  try {
    songs = await audioQuery.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );
  } catch (e) {
    songs = [];
  }

  return songs;
});
