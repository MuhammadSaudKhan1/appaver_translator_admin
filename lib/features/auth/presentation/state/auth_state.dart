import 'package:freezed_annotation/freezed_annotation.dart';
import '../../domain/entities/user.dart';

part 'auth_state.freezed.dart';

/// Auth state using freezed for type-safe state machine.
/// Represents all possible states of authentication.
@freezed
class AuthState with _$AuthState {
  /// Initial state when app starts
  const factory AuthState.initial() = _Initial;
  
  /// Loading state during authentication operations
  const factory AuthState.loading() = _Loading;
  
  /// Authenticated state with user data
  const factory AuthState.authenticated({
    required User user,
  }) = _Authenticated;
  
  /// Unauthenticated state
  const factory AuthState.unauthenticated() = _Unauthenticated;
  
  /// Error state with message
  const factory AuthState.error({
    required String message,
  }) = _Error;
}
