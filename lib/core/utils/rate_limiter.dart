/// Helper class for rate limiting API calls.
/// Follows Single Responsibility Principle - only handles rate limiting.
class RateLimiter {
  DateTime _lastCall = DateTime.fromMillisecondsSinceEpoch(0);

  /// Ensures minimum spacing between consecutive calls.
  /// 
  /// [minSpacing] - Minimum duration between calls (default: 200ms)
  /// 
  /// If called too soon after the previous call, this will delay
  /// until the minimum spacing is satisfied.
  Future<void> throttle([
    Duration minSpacing = const Duration(milliseconds: 200),
  ]) async {
    final now = DateTime.now();
    final diff = now.difference(_lastCall);
    
    if (diff < minSpacing) {
      await Future.delayed(minSpacing - diff);
    }
    
    _lastCall = DateTime.now();
  }

  /// Resets the rate limiter state.
  /// Useful for testing or when starting a new session.
  void reset() {
    _lastCall = DateTime.fromMillisecondsSinceEpoch(0);
  }
}
