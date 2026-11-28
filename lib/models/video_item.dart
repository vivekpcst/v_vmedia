import 'dart:io';
import 'package:photo_manager/photo_manager.dart';

class VideoItem {
  final String id;
  final String title;
  final Duration? duration;
  final int width;
  final int height;
  final DateTime? created;
  final AssetEntity entity;

  const VideoItem({
    required this.id,
    required this.title,
    required this.entity,
    this.duration,
    this.width = 0,
    this.height = 0,
    this.created,
  });

  static Future<VideoItem> fromAsset(AssetEntity asset) async {
    final refreshed = await asset.obtainForNewProperties();
    final a = refreshed ?? asset;

    return VideoItem(
      id: a.id,
      title: a.title ?? 'Untitled',
      entity: a,
      duration: _resolveDuration(a.duration),
      width: a.width,
      height: a.height,
      created: a.createDateTime,
    );
  }

  static Duration? _resolveDuration(int raw) {
    if (raw <= 0) return null;
    // Heuristic: > 10000 → assume milliseconds
    if (raw > 10000) return Duration(milliseconds: raw);
    return Duration(seconds: raw);
  }

  Future<File?> get file async => entity.file;
}
