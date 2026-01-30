import 'dart:math';
import '../errors/exceptions.dart';

/// Helper class for retrying operations with exponential backoff and jitter.
/// Follows Single Responsibility Principle - only handles retry logic.
class RetryHelper {
  /// Executes an action with retry logic.
  /// 
  /// [action] - The async operation to retry
  /// [maxAttempts] - Maximum number of retry attempts (default: 4)
  /// [initialDelay] - Initial delay before first retry (default: 300ms)
  /// [maxDelay] - Maximum delay between retries (default: 3s)
  /// 
  /// Throws the last exception if all retries fail.
  Future<T> execute<T>(
    Future<T> Function() action, {
    int maxAttempts = 4,
    Duration initialDelay = const Duration(milliseconds: 300),
    Duration maxDelay = const Duration(seconds: 3),
  }) async {
    var attempt = 0;
    var delay = initialDelay;
    final random = Random();

    while (true) {
      try {
        return await action();
      } on RateLimitException catch (e) {
        if (attempt >= maxAttempts - 1) {
          rethrow;
        }
        // For rate limit, use longer delays
        final jitter = Duration(milliseconds: random.nextInt(150));
        await Future.delayed(delay + jitter);
        attempt++;
        delay = Duration(milliseconds: (delay.inMilliseconds * 2));
        if (delay > maxDelay) {
          delay = maxDelay;
        }
      } catch (e) {
        if (attempt >= maxAttempts - 1) {
          rethrow;
        }
        // For other errors, retry with backoff
        final jitter = Duration(milliseconds: random.nextInt(150));
        await Future.delayed(delay + jitter);
        attempt++;
        delay = Duration(milliseconds: (delay.inMilliseconds * 2));
        if (delay > maxDelay) {
          delay = maxDelay;
        }
      }
    }
  }
}
