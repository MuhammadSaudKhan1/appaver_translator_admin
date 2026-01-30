/// Base class for all failures in the application.
/// Failures represent errors that have been handled and converted
/// from exceptions in the data layer.
abstract class Failure {
  final String message;
  const Failure(this.message);

  @override
  String toString() => message;
}

/// Failure when network operations fail
class NetworkFailure extends Failure {
  const NetworkFailure([String message = 'Network connection failed']) 
      : super(message);
}

/// Failure when authentication fails
class AuthenticationFailure extends Failure {
  const AuthenticationFailure([String message = 'Authentication failed']) 
      : super(message);
}

/// Failure when user doesn't have required permissions
class AuthorizationFailure extends Failure {
  const AuthorizationFailure([String message = 'Access denied']) 
      : super(message);
}

/// Failure when input validation fails
class ValidationFailure extends Failure {
  const ValidationFailure(String message) : super(message);
}

/// Failure when server returns an error
class ServerFailure extends Failure {
  const ServerFailure([String message = 'Server error occurred']) 
      : super(message);
}

/// Failure when cache operations fail
class CacheFailure extends Failure {
  const CacheFailure([String message = 'Cache operation failed']) 
      : super(message);
}

/// Failure when rate limit is exceeded
class RateLimitFailure extends Failure {
  const RateLimitFailure([String message = 'Too many requests. Please try again later.']) 
      : super(message);
}

/// Generic failure for unexpected errors
class UnexpectedFailure extends Failure {
  const UnexpectedFailure([String message = 'An unexpected error occurred']) 
      : super(message);
}
