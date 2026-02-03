import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/validators.dart';
import '../entities/user.dart';
import '../repositories/i_auth_repository.dart';

/// Use case for logging in a user.
/// Follows Single Responsibility Principle - only handles login business logic.
class LoginUseCase {
  final IAuthRepository _repository;
  final EmailValidator _emailValidator;
  final PasswordValidator _passwordValidator;

  LoginUseCase(
    this._repository,
    this._emailValidator,
    this._passwordValidator,
  );

  /// Executes the login use case.
  ///
  /// Validates email and password, attempts login, and checks admin status.
  /// Returns Either a Failure or the authenticated User.
  Future<Either<Failure, User>> call({
    required String email,
    required String password,
  }) async {
    // Validate email
    if (!_emailValidator.isValid(email)) {
      return left(ValidationFailure(_emailValidator.getErrorMessage(email)!));
    }

    // Validate password
    if (!_passwordValidator.isValid(password)) {
      return left(ValidationFailure(_passwordValidator.getUserFriendlyError()));
    }

    // Attempt login
    final loginResult = await _repository.login(
      email: email,
      password: password,
    );

    // Check admin status if login successful
    if (loginResult.isLeft()) {
      return loginResult;
    }

    final user = loginResult.getRight().toNullable()!;
    final adminCheck = await _repository.checkAdminStatus();

    return adminCheck.fold(
      (failure) => left(failure),
      (isAdmin) {
        if (!isAdmin) {
          print('User is not admin: $user');
          // Logout if not admin
          _repository.logout();
          return left(const AuthorizationFailure(
              'Access denied. Admin privileges required.'));
        }
        return right(user);
      },
    );
  }
}
