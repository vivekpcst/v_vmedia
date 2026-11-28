import 'dart:io';
import 'package:v_media/core/services/connectivity_plus.dart';
import 'audio_cache_service.dart';
import 'retry_policy.dart';

enum CacheSource { cache, downloaded }

class CacheResult {
  final File file;
  final CacheSource source;
  const CacheResult(this.file, this.source);
}

class CacheRepository {
  final AudioCacheService cache;
  final ConnectivityService connectivity;
  final RetryPolicy policy;

  CacheRepository({
    AudioCacheService? cache,
    ConnectivityService? connectivity,
    RetryPolicy? policy,
  }) : cache = cache ?? AudioCacheService(),
       connectivity = connectivity ?? ConnectivityService(),
       policy =
           policy ??
           const RetryPolicy(
             maxAttempts: 4,
             initialDelay: Duration(milliseconds: 500),
             maxDelay: Duration(seconds: 8),
             multiplier: 2.0,
             jitter: 0.25,
           );

  Future<CacheResult> getLocalFile(
    String url, {
    Map<String, String>? headers,
    void Function(int attempt, Object err, Duration next)? onRetry,
    void Function(int received, int? total)? onProgress,
  }) async {
    // Fast path — cache hit.
    final cached = await cache.getCachedFile(url);
    if (cached != null) {
      return CacheResult(cached, CacheSource.cache);
    }

    // Slow path — download with retry.
    final file = await policy.run<File>(
      () async {
        // Check connectivity before each attempt.
        if (!await connectivity.isOnline()) {
          throw const SocketException('No internet connection');
        }
        return cache.download(url, headers: headers, onProgress: onProgress);
      },
      shouldRetry: () async => connectivity.isOnline(),
      onRetry: onRetry,
    );

    return CacheResult(file, CacheSource.downloaded);
  }
}
