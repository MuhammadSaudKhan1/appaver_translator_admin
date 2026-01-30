import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/i_auth_repository.dart';

/// Use case for logging out the current user.
/// Follows Single Responsibility Principle - only handles logout business logic.
class LogoutUseCase {
  final IAuthRepository _repository;

  LogoutUseCase(this._repository);

  /// Executes the logout use case.
  /// Returns Either a Failure or void on success.
  Future<Either<Failure, void>> call() async {
    return await _repository.logout();
  }
}
