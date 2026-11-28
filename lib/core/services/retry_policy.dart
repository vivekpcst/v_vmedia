import 'dart:async';
import 'dart:math';

class RetryPolicy {
  final int maxAttempts;
  final Duration initialDelay;
  final Duration maxDelay;
  final double multiplier;
  final double jitter;
  final Future<bool> Function()? shouldRetry;

  const RetryPolicy({
    this.maxAttempts = 4,
    this.initialDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 8),
    this.multiplier = 2.0,
    this.jitter = 0.25,
    this.shouldRetry,
  });

  /// Runs [task]. Retries on any [Exception] up to [maxAttempts].
  Future<T> run<T>(
    Future<T> Function() task, {
    void Function(int attempt, Object error, Duration nextDelay)? onRetry,
    required Future<bool> Function() shouldRetry,
  }) async {
    var attempt = 0;
    while (true) {
      attempt++;
      try {
        return await task();
      } catch (e) {
        final isLast = attempt >= maxAttempts;

        if (isLast) rethrow;

        // Optional pre-check (e.g., connectivity)
        final ok = await shouldRetry.call();
        if (!ok) rethrow;

        final delay = _delayFor(attempt);
        onRetry?.call(attempt, e, delay);
        await Future.delayed(delay);
      }
    }
  }

  Duration _delayFor(int attempt) {
    final exp = pow(multiplier, attempt - 1).toDouble();
    var ms = initialDelay.inMilliseconds * exp;
    ms = ms.clamp(0, maxDelay.inMilliseconds.toDouble());

    if (jitter > 0) {
      final rnd = Random();
      final factor = 1 + (rnd.nextDouble() * 2 - 1) * jitter;
      ms *= factor;
    }
    return Duration(milliseconds: ms.round());
  }
}
