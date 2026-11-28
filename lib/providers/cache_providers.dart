import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:v_media/core/services/audio_cache_service.dart';
import 'package:v_media/core/services/cache_repository.dart';
import 'package:v_media/core/services/connectivity_plus.dart';
import 'package:v_media/core/services/retry_policy.dart';

final audioCacheServiceProvider = Provider<AudioCacheService>((ref) {
  return AudioCacheService();
});

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityService();
});

final retryPolicyProvider = Provider<RetryPolicy>((ref) {
  return const RetryPolicy(
    maxAttempts: 4,
    initialDelay: Duration(milliseconds: 500),
    maxDelay: Duration(seconds: 8),
    multiplier: 2.0,
    jitter: 0.25,
  );
});

final cacheRepositoryProvider = Provider<CacheRepository>((ref) {
  return CacheRepository(
    cache: ref.watch(audioCacheServiceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
    policy: ref.watch(retryPolicyProvider),
  );
});

/// Emits true/false whenever network status changes.
final connectivityStreamProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityServiceProvider).onStatusChange();
});

/// Current cache size in bytes (refreshable).
final cacheSizeProvider = FutureProvider<int>((ref) async {
  return ref.watch(audioCacheServiceProvider).cacheSize();
});
