import 'dart:io';
import 'dart:convert' show utf8;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';

class AudioCacheService {
  static const _folder = 'audio_cache';

  Directory? _cacheDir;

  Future<Directory> _getCacheDir() async {
    if (_cacheDir != null) return _cacheDir!;
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/$_folder');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cacheDir = dir;
    return dir;
  }

  String _keyFor(String url) {
    final bytes = utf8.encode(url);
    return md5.convert(bytes).toString();
  }

  String _extensionFor(String url) {
    final path = Uri.parse(url).path;
    final dot = path.lastIndexOf('.');
    if (dot == -1) return '.mp3';
    final ext = path.substring(dot);
    return ext.length <= 5 ? ext : '.mp3';
  }

  Future<File?> getCachedFile(String url) async {
    final dir = await _getCacheDir();
    final file = File('${dir.path}/${_keyFor(url)}${_extensionFor(url)}');
    return await file.exists() ? file : null;
  }

  Future<File> download(
    String url, {
    Map<String, String>? headers,
    void Function(int received, int? total)? onProgress,
    void Function()? onCancelCheck, // optional cancellation hook
  }) async {
    final dir = await _getCacheDir();
    final finalFile = File('${dir.path}/${_keyFor(url)}${_extensionFor(url)}');
    final partFile = File('${finalFile.path}.part');

    // Already cached?
    if (await finalFile.exists()) return finalFile;

    final client = http.Client();
    try {
      final req = http.Request('GET', Uri.parse(url));
      if (headers != null) req.headers.addAll(headers);

      final res = await client.send(req);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException(
          'Download failed: HTTP ${res.statusCode}',
          uri: Uri.parse(url),
        );
      }

      final sink = partFile.openWrite();
      var received = 0;
      final total = res.contentLength;

      await for (final chunk in res.stream) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
        onCancelCheck?.call();
      }
      await sink.flush();
      await sink.close();

      // Atomic-ish rename
      if (await finalFile.exists()) await finalFile.delete();
      await partFile.rename(finalFile.path);

      return finalFile;
    } catch (e) {
      if (await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      client.close();
    }
  }

  /// Deletes a single cached file.
  Future<void> evict(String url) async {
    final file = await getCachedFile(url);
    if (file != null) await file.delete();
  }

  /// Clears the entire cache.
  Future<void> clearAll() async {
    final dir = await _getCacheDir();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
      _cacheDir = null;
    }
  }

  /// Total size in bytes.
  Future<int> cacheSize() async {
    final dir = await _getCacheDir();
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final f in dir.list()) {
      if (f is File) total += await f.length();
    }
    return total;
  }
}
