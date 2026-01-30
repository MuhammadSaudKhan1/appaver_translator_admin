import 'package:appwrite/appwrite.dart';
import '../../../../core/config.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/utils/rate_limiter.dart';
import '../../../../core/utils/retry_helper.dart';
import '../models/user_model.dart';

/// Interface for authentication remote data source.
/// Follows Interface Segregation Principle.
abstract class IAuthRemoteDataSource {
  Future<UserModel> login({
    required String email,
    required String password,
  });
  
  Future<void> logout();
  
  Future<UserModel?> getCurrentUser();
  
  Future<bool> checkAdminStatus();
}

/// Implementation of authentication remote data source using Appwrite.
/// Follows Dependency Inversion Principle - depends on abstractions (Account, Teams).
class AppwriteAuthRemoteDataSource implements IAuthRemoteDataSource {
  final Account _account;
  final Teams _teams;
  final RetryHelper _retryHelper;
  final RateLimiter _rateLimiter;

  AppwriteAuthRemoteDataSource({
    required Account account,
    required Teams teams,
    required RetryHelper retryHelper,
    required RateLimiter rateLimiter,
  })  : _account = account,
        _teams = teams,
        _retryHelper = retryHelper,
        _rateLimiter = rateLimiter;

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      await _rateLimiter.throttle();
      
      // Create session
      await _retryHelper.execute(() async {
        return await _account.createEmailPasswordSession(
          email: email.trim(),
          password: password,
        );
      });

      // Get user details
      final user = await _retryHelper.execute(() async {
        return await _account.get();
      });

      return UserModel(
        id: user.$id,
        email: user.email,
        isAdmin: false, // Will be set by checkAdminStatus
      );
    } on AppwriteException catch (e) {
      if (e.code == 429) {
        throw const RateLimitException();
      } else if (e.code == 401) {
        throw const AuthenticationException('Invalid email or password');
      }
      throw ServerException(e.message ?? 'Login failed', e.code);
    } catch (e) {
      throw ServerException('Login failed: ${e.toString()}');
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _account.deleteSessions();
    } on AppwriteException catch (e) {
      // Ignore errors during logout
      // User should be logged out locally even if server call fails
    } catch (e) {
      // Ignore errors during logout
    }
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    try {
      await _rateLimiter.throttle();
      
      final user = await _retryHelper.execute(() async {
        return await _account.get();
      });

      return UserModel(
        id: user.$id,
        email: user.email,
        isAdmin: false, // Will be set by checkAdminStatus
      );
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        return null; // Not authenticated
      }
      throw ServerException(e.message ?? 'Failed to get user', e.code);
    } catch (e) {
      throw ServerException('Failed to get user: ${e.toString()}');
    }
  }

  @override
  Future<bool> checkAdminStatus() async {
    if (AppConfig.adminTeamId.isEmpty) return false;
    
    try {
      await _rateLimiter.throttle();
      
      final teamsList = await _retryHelper.execute(() async {
        return await _teams.list();
      });

      return teamsList.teams.any((team) => team.$id == AppConfig.adminTeamId);
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        throw const AuthenticationException('Not authenticated');
      }
      throw ServerException(e.message ?? 'Failed to check admin status', e.code);
    } catch (e) {
      throw ServerException('Failed to check admin status: ${e.toString()}');
    }
  }
}
