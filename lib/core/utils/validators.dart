/// Email validator following Single Responsibility Principle.
class EmailValidator {
  static final _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  /// Validates email format.
  /// Returns true if email is valid, false otherwise.
  bool isValid(String email) {
    return _emailRegex.hasMatch(email.trim());
  }

  /// Gets validation error message if email is invalid.
  /// Returns null if email is valid.
  String? getErrorMessage(String email) {
    if (email.trim().isEmpty) {
      return 'Email is required';
    }
    if (!isValid(email)) {
      return 'Invalid email format';
    }
    return null;
  }
}

/// Password validator following Single Responsibility Principle.
class PasswordValidator {
  /// Validates password strength.
  /// Password must:
  /// - Be at least 8 characters long
  /// - Contain at least one uppercase letter
  /// - Contain at least one lowercase letter
  /// - Contain at least one number
  /// - Contain at least one special character
  bool isValid(String password) {
    if (password.length < 8) return false;
    if (!password.contains(RegExp(r'[A-Z]'))) return false;
    if (!password.contains(RegExp(r'[a-z]'))) return false;
    if (!password.contains(RegExp(r'[0-9]'))) return false;
    if (!password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) return false;
    return true;
  }

  /// Gets validation error message if password is invalid.
  /// Returns null if password is valid.
  String? getErrorMessage(String password) {
    if (password.isEmpty) {
      return 'Password is required';
    }
    if (password.length < 8) {
      return 'Password must be at least 8 characters long';
    }
    if (!password.contains(RegExp(r'[A-Z]'))) {
      return 'Password must contain at least one uppercase letter';
    }
    if (!password.contains(RegExp(r'[a-z]'))) {
      return 'Password must contain at least one lowercase letter';
    }
    if (!password.contains(RegExp(r'[0-9]'))) {
      return 'Password must contain at least one number';
    }
    if (!password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      return 'Password must contain at least one special character';
    }
    return null;
  }

  /// Gets a user-friendly error message for display.
  String getUserFriendlyError() {
    return 'Password must be at least 8 characters with uppercase, lowercase, number, and special character';
  }
}
