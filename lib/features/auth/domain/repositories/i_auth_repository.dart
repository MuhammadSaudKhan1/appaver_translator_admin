import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user.dart';

/// Repository interface for authentication operations.
/// Follows Dependency Inversion Principle - high-level modules depend on abstractions.
abstract class IAuthRepository {
  /// Attempts to log in with email and password.
  /// Returns Either a Failure or the authenticated User.
  Future<Either<Failure, User>> login({
    required String email,
    required String password,
  });

  /// Logs out the current user.
  /// Returns Either a Failure or void on success.
  Future<Either<Failure, void>> logout();

  /// Gets the currently authenticated user.
  /// Returns Either a Failure or the User (null if not authenticated).
  Future<Either<Failure, User?>> getCurrentUser();

  /// Checks if the current user has admin privileges.
  /// Returns Either a Failure or a boolean indicating admin status.
  Future<Either<Failure, bool>> checkAdminStatus();
}
