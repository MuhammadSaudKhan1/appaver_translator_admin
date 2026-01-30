import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user.dart';
import '../repositories/i_auth_repository.dart';

/// Use case for getting the currently authenticated user.
/// Follows Single Responsibility Principle - only handles getting current user.
class GetCurrentUserUseCase {
  final IAuthRepository _repository;

  GetCurrentUserUseCase(this._repository);

  /// Executes the get current user use case.
  /// Returns Either a Failure or the User (null if not authenticated).
  Future<Either<Failure, User?>> call() async {
    return await _repository.getCurrentUser();
  }
}
