import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/i_auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

/// Implementation of the auth repository.
/// Converts exceptions from data sources to failures for the domain layer.
/// Follows Dependency Inversion Principle - depends on IAuthRemoteDataSource abstraction.
class AuthRepositoryImpl implements IAuthRepository {
  final IAuthRemoteDataSource _remoteDataSource;

  AuthRepositoryImpl({
    required IAuthRemoteDataSource remoteDataSource,
  }) : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, User>> login({
    required String email,
    required String password,
  }) async {
    try {
      final userModel = await _remoteDataSource.login(
        email: email,
        password: password,
      );
      return right(userModel.toEntity());
    } on RateLimitException catch (e) {
      return left(RateLimitFailure(e.message));
    } on AuthenticationException catch (e) {
      return left(AuthenticationFailure(e.message));
    } on NetworkException catch (e) {
      return left(NetworkFailure(e.message));
    } on ServerException catch (e) {
      return left(ServerFailure(e.message));
    } catch (e) {
      return left(UnexpectedFailure('Login failed: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await _remoteDataSource.logout();
      return right(null);
    } on ServerException catch (e) {
      return left(ServerFailure(e.message));
    } catch (e) {
      return left(UnexpectedFailure('Logout failed: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, User?>> getCurrentUser() async {
    try {
      final userModel = await _remoteDataSource.getCurrentUser();
      if (userModel == null) {
        return right(null);
      }
      return right(userModel.toEntity());
    } on ServerException catch (e) {
      return left(ServerFailure(e.message));
    } catch (e) {
      return left(UnexpectedFailure('Failed to get user: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, bool>> checkAdminStatus() async {
    try {
      final isAdmin = await _remoteDataSource.checkAdminStatus();
      return right(isAdmin);
    } on AuthenticationException catch (e) {
      return left(AuthenticationFailure(e.message));
    } on ServerException catch (e) {
      return left(ServerFailure(e.message));
    } catch (e) {
      return left(UnexpectedFailure('Failed to check admin status: ${e.toString()}'));
    }
  }
}
