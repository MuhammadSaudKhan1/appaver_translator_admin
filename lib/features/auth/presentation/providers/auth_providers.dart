import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/appwrite_client.dart';
import '../../../../core/utils/rate_limiter.dart';
import '../../../../core/utils/retry_helper.dart';
import '../../../../core/utils/validators.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/repositories/i_auth_repository.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../state/auth_state.dart';
import '../viewmodels/auth_viewmodel.dart';

// ============================================================================
// Utilities
// ============================================================================

final retryHelperProvider = Provider<RetryHelper>((ref) => RetryHelper());

final rateLimiterProvider = Provider<RateLimiter>((ref) => RateLimiter());

final emailValidatorProvider = Provider<EmailValidator>((ref) => EmailValidator());

final passwordValidatorProvider = Provider<PasswordValidator>((ref) => PasswordValidator());

// ============================================================================
// Data Sources
// ============================================================================

final authRemoteDataSourceProvider = Provider<IAuthRemoteDataSource>((ref) {
  return AppwriteAuthRemoteDataSource(
    account: ref.read(accountProvider),
    teams: ref.read(teamsProvider),
    retryHelper: ref.read(retryHelperProvider),
    rateLimiter: ref.read(rateLimiterProvider),
  );
});

// ============================================================================
// Repositories
// ============================================================================

final authRepositoryProvider = Provider<IAuthRepository>((ref) {
  return AuthRepositoryImpl(
    remoteDataSource: ref.read(authRemoteDataSourceProvider),
  );
});

// ============================================================================
// Use Cases
// ============================================================================

final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(
    ref.read(authRepositoryProvider),
    ref.read(emailValidatorProvider),
    ref.read(passwordValidatorProvider),
  );
});

final logoutUseCaseProvider = Provider<LogoutUseCase>((ref) {
  return LogoutUseCase(ref.read(authRepositoryProvider));
});

final getCurrentUserUseCaseProvider = Provider<GetCurrentUserUseCase>((ref) {
  return GetCurrentUserUseCase(ref.read(authRepositoryProvider));
});

// ============================================================================
// ViewModel
// ============================================================================

final authViewModelProvider = StateNotifierProvider<AuthViewModel, AuthState>((ref) {
  return AuthViewModel(
    ref.read(loginUseCaseProvider),
    ref.read(logoutUseCaseProvider),
    ref.read(getCurrentUserUseCaseProvider),
  );
});
