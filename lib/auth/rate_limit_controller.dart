import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';

class RateLimitState {
  final Map<String, List<DateTime>> attempts;
  final Map<String, DateTime> lockouts;
  
  const RateLimitState({
    this.attempts = const {},
    this.lockouts = const {},
  });
  
  RateLimitState copyWith({
    Map<String, List<DateTime>>? attempts,
    Map<String, DateTime>? lockouts,
  }) {
    return RateLimitState(
      attempts: attempts ?? this.attempts,
      lockouts: lockouts ?? this.lockouts,
    );
  }
}

class RateLimitController extends StateNotifier<RateLimitState> {
  static const int maxAttempts = 5;
  static const Duration attemptWindow = Duration(minutes: 15);
  static const Duration lockoutDuration = Duration(minutes: 30);
  
  Timer? _cleanupTimer;
  
  RateLimitController() : super(const RateLimitState()) {
    _startCleanupTimer();
  }
  
  void _startCleanupTimer() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      _cleanupExpiredEntries();
    });
  }
  
  void _cleanupExpiredEntries() {
    final now = DateTime.now();
    final newAttempts = <String, List<DateTime>>{};
    final newLockouts = <String, DateTime>{};
    
    // Clean expired attempts
    for (final entry in state.attempts.entries) {
      final validAttempts = entry.value
          .where((time) => now.difference(time) < attemptWindow)
          .toList();
      
      if (validAttempts.isNotEmpty) {
        newAttempts[entry.key] = validAttempts;
      }
    }
    
    // Clean expired lockouts
    for (final entry in state.lockouts.entries) {
      if (now.isBefore(entry.value)) {
        newLockouts[entry.key] = entry.value;
      }
    }
    
    if (newAttempts.length != state.attempts.length || 
        newLockouts.length != state.lockouts.length) {
      state = state.copyWith(attempts: newAttempts, lockouts: newLockouts);
    }
  }
  
  bool isLockedOut(String identifier) {
    final lockout = state.lockouts[identifier];
    if (lockout == null) return false;
    
    if (DateTime.now().isAfter(lockout)) {
      // Lockout expired, remove it
      final newLockouts = Map<String, DateTime>.from(state.lockouts);
      newLockouts.remove(identifier);
      state = state.copyWith(lockouts: newLockouts);
      return false;
    }
    
    return true;
  }
  
  Duration? getRemainingLockoutTime(String identifier) {
    final lockout = state.lockouts[identifier];
    if (lockout == null) return null;
    
    final remaining = lockout.difference(DateTime.now());
    return remaining.isNegative ? null : remaining;
  }
  
  bool canAttempt(String identifier) {
    if (isLockedOut(identifier)) return false;
    
    final attempts = state.attempts[identifier] ?? [];
    final recentAttempts = attempts
        .where((time) => DateTime.now().difference(time) < attemptWindow)
        .toList();
    
    return recentAttempts.length < maxAttempts;
  }
  
  void recordAttempt(String identifier) {
    final now = DateTime.now();
    final attempts = List<DateTime>.from(state.attempts[identifier] ?? []);
    attempts.add(now);
    
    // Keep only attempts within the window
    final validAttempts = attempts
        .where((time) => now.difference(time) < attemptWindow)
        .toList();
    
    final newAttempts = Map<String, List<DateTime>>.from(state.attempts);
    newAttempts[identifier] = validAttempts;
    
    // Check if this triggers a lockout
    final newLockouts = Map<String, DateTime>.from(state.lockouts);
    if (validAttempts.length >= maxAttempts) {
      newLockouts[identifier] = now.add(lockoutDuration);
    }
    
    state = state.copyWith(attempts: newAttempts, lockouts: newLockouts);
  }
  
  int getRemainingAttempts(String identifier) {
    if (isLockedOut(identifier)) return 0;
    
    final attempts = state.attempts[identifier] ?? [];
    final recentAttempts = attempts
        .where((time) => DateTime.now().difference(time) < attemptWindow)
        .toList();
    
    return (maxAttempts - recentAttempts.length).clamp(0, maxAttempts);
  }
  
  void resetAttempts(String identifier) {
    final newAttempts = Map<String, List<DateTime>>.from(state.attempts);
    final newLockouts = Map<String, DateTime>.from(state.lockouts);
    
    newAttempts.remove(identifier);
    newLockouts.remove(identifier);
    
    state = state.copyWith(attempts: newAttempts, lockouts: newLockouts);
  }
  
  @override
  void dispose() {
    _cleanupTimer?.cancel();
    super.dispose();
  }
}

final rateLimitControllerProvider = StateNotifierProvider<RateLimitController, RateLimitState>((ref) {
  return RateLimitController();
});
