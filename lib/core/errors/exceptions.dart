/// Base class for all exceptions in the data layer.
/// Exceptions are thrown by data sources and converted to Failures
/// by repositories.
abstract class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

/// Exception when server operations fail
class ServerException extends AppException {
  final int? statusCode;
  
  const ServerException(String message, [this.statusCode]) : super(message);
}

/// Exception when cache operations fail
class CacheException extends AppException {
  const CacheException([String message = 'Cache operation failed']) 
      : super(message);
}

/// Exception when network operations fail
class NetworkException extends AppException {
  const NetworkException([String message = 'Network connection failed']) 
      : super(message);
}

/// Exception when rate limit is exceeded
class RateLimitException extends AppException {
  const RateLimitException([String message = 'Rate limit exceeded']) 
      : super(message);
}

/// Exception when authentication fails
class AuthenticationException extends AppException {
  const AuthenticationException([String message = 'Authentication failed']) 
      : super(message);
}

/// Exception when authorization fails
class AuthorizationException extends AppException {
  const AuthorizationException([String message = 'Access denied']) 
      : super(message);
}
