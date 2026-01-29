import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math';
import '../core/appwrite_client.dart';
import '../core/config.dart';

class AuthState {
  final bool loading;
  final bool isAuthenticated;
  final bool isAdmin;
  final String? userId;
  final String? email;
  final String? error;
  const AuthState({
    this.loading = false,
    this.isAuthenticated = false,
    this.isAdmin = false,
    this.userId,
    this.email,
    this.error,
  });
  AuthState copyWith({
    bool? loading,
    bool? isAuthenticated,
    bool? isAdmin,
    String? userId,
    String? email,
    String? error,
  }) {
    return AuthState(
      loading: loading ?? this.loading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isAdmin: isAdmin ?? this.isAdmin,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      error: error,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  final Account account;
  final Teams teams;
  
  AuthController(this.account, this.teams) : super(const AuthState()) {
    restoreSession();
  }

  DateTime _lastCall = DateTime.fromMillisecondsSinceEpoch(0);
  
  Future<void> _rateGate(
      [Duration minSpacing = const Duration(milliseconds: 200)]) async {
    final now = DateTime.now();
    final diff = now.difference(_lastCall);
    if (diff < minSpacing) {
      await Future.delayed(minSpacing - diff);
    }
    _lastCall = DateTime.now();
  }

  Future<T> _withRetry<T>(Future<T> Function() action,
      {int maxAttempts = 4,
      Duration initialDelay = const Duration(milliseconds: 300)}) async {
    var attempt = 0;
    var delay = initialDelay;
    final rnd = Random();
    while (true) {
      try {
        await _rateGate();
        return await action();
      } on AppwriteException catch (e) {
        if (e.code == 429 && attempt < maxAttempts - 1) {
          final jitter = Duration(milliseconds: rnd.nextInt(150));
          await Future.delayed(delay + jitter);
          attempt++;
          delay *= 2;
          if (delay > const Duration(seconds: 3)) {
            delay = const Duration(seconds: 3);
          }
          continue;
        }
        rethrow;
      } catch (_) {
        if (attempt < maxAttempts - 1) {
          final jitter = Duration(milliseconds: rnd.nextInt(150));
          await Future.delayed(delay + jitter);
          attempt++;
          delay *= 2;
          if (delay > const Duration(seconds: 3)) {
            delay = const Duration(seconds: 3);
          }
          continue;
        }
        rethrow;
      }
    }
  }

  Future<void> restoreSession() async {
    // Always logout - no session persistence
    await logout();
  }

  Future<bool> _checkAdmin() async {
    if (AppConfig.adminTeamId.isEmpty) return false;
    try {
      final list = await _withRetry(() => teams.list());
      return list.teams.any((t) => t.$id == AppConfig.adminTeamId);
    } catch (_) {
      return false;
    }
  }
  
  bool _validateEmail(String email) {
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email.trim());
  }
  
  bool _validatePassword(String password) {
    if (password.length < 8) return false;
    if (!password.contains(RegExp(r'[A-Z]'))) return false;
    if (!password.contains(RegExp(r'[a-z]'))) return false;
    if (!password.contains(RegExp(r'[0-9]'))) return false;
    if (!password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) return false;
    return true;
  }

  Future<void> loginWithEmail(String email, String password) async {
    if (!_validateEmail(email)) {
      state = state.copyWith(error: 'Invalid email format');
      return;
    }
    
    if (!_validatePassword(password)) {
      state = state.copyWith(
        error: 'Password must be at least 8 characters with uppercase, lowercase, number, and special character',
      );
      return;
    }
    
    state = state.copyWith(loading: true, error: null);
    try {
      // Check if user is admin before creating session
      final tempClient = Client()
          .setEndpoint(AppConfig.endpoint)
          .setProject(AppConfig.projectId);
      final tempAccount = Account(tempClient);
      await _withRetry(() =>
          tempAccount.createEmailPasswordSession(email: email.trim(), password: password));
      
      final user = await _withRetry(() => tempAccount.get());
      final isAdmin = await _checkAdmin();
      
      await tempAccount.deleteSessions();
      
      if (!isAdmin) {
        state = state.copyWith(
          loading: false,
          error: 'Access denied',
        );
        return;
      }
      
      // Create the actual session now that we know they're admin
      await _withRetry(() =>
          account.createEmailPasswordSession(email: email.trim(), password: password));
      
      state = state.copyWith(
        loading: false,
        isAuthenticated: true,
        isAdmin: true,
        userId: user.$id,
        email: user.email,
      );
    } on AppwriteException catch (e) {
      String errorMessage = 'Invalid credentials';
      if (e.code == 429) {
        errorMessage = 'Too many attempts. Please try again later.';
      } else if (e.code == 401) {
        errorMessage = 'Invalid email or password';
      }
      
      state = state.copyWith(
        loading: false,
        error: errorMessage,
      );
    } catch (_) {
      state = state.copyWith(
        loading: false,
        error: 'Login failed. Please try again.',
      );
    }
  }

  Future<void> logout() async {
    try {
      await account.deleteSessions();
    } catch (_) {}
    state = const AuthState();
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final account = ref.read(accountProvider);
  final teams = ref.read(teamsProvider);
  return AuthController(account, teams);
});
