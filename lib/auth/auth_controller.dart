import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  Future<void> restoreSession() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final user = await account.get();
      final isAdmin = await _checkAdmin();
      state = state.copyWith(
        loading: false,
        isAuthenticated: true,
        isAdmin: isAdmin,
        userId: user.$id,
        email: user.email,
      );
    } catch (_) {
      state = state.copyWith(
          loading: false, isAuthenticated: false, isAdmin: false);
    }
  }

  Future<bool> _checkAdmin() async {
    if (AppConfig.adminTeamId.isEmpty) return false;
    try {
      final memberships =
          await teams.listMemberships(teamId: AppConfig.adminTeamId);
      return memberships.memberships.any((m) => m.userId == state.userId);
    } catch (_) {
      return false;
    }
  }

  Future<void> loginWithEmail(String email, String password) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await account.createEmailPasswordSession(
          email: email, password: password);
      final user = await account.get();
      final isAdmin = await _checkAdmin();
      if (!isAdmin) {
        await logout();
        state = state.copyWith(loading: false, error: 'Not authorized');
        return;
      }
      state = state.copyWith(
        loading: false,
        isAuthenticated: true,
        isAdmin: true,
        userId: user.$id,
        email: user.email,
      );
    } on AppwriteException catch (e) {
      state =
          state.copyWith(loading: false, error: e.message ?? 'Login failed');
    } catch (e) {
      state = state.copyWith(loading: false, error: 'Login failed');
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
