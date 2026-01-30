import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../state/auth_state.dart';

/// ViewModel for authentication.
/// Manages auth state and coordinates use cases.
/// Follows MVVM pattern - separates business logic from UI.
class AuthViewModel extends StateNotifier<AuthState> {
  final LoginUseCase _loginUseCase;
  final LogoutUseCase _logoutUseCase;
  final GetCurrentUserUseCase _getCurrentUserUseCase;

  AuthViewModel(
    this._loginUseCase,
    this._logoutUseCase,
    this._getCurrentUserUseCase,
  ) : super(const AuthState.initial()) {
    _checkAuthStatus();
  }

  /// Checks authentication status on initialization
  Future<void> _checkAuthStatus() async {
    state = const AuthState.loading();
    
    final result = await _getCurrentUserUseCase();
    
    result.fold(
      (failure) => state = const AuthState.unauthenticated(),
      (user) {
        if (user != null) {
          state = AuthState.authenticated(user: user);
        } else {
          state = const AuthState.unauthenticated();
        }
      },
    );
  }

  /// Attempts to log in with email and password
  Future<void> login(String email, String password) async {
    state = const AuthState.loading();

    final result = await _loginUseCase(
      email: email,
      password: password,
    );

    result.fold(
      (failure) => state = AuthState.error(message: failure.message),
      (user) => state = AuthState.authenticated(user: user),
    );
  }

  /// Logs out the current user
  Future<void> logout() async {
    final result = await _logoutUseCase();
    
    result.fold(
      (failure) => state = AuthState.error(message: failure.message),
      (_) => state = const AuthState.unauthenticated(),
    );
  }

  /// Clears error state
  void clearError() {
    state.whenOrNull(
      error: (_) => state = const AuthState.unauthenticated(),
    );
  }
}
