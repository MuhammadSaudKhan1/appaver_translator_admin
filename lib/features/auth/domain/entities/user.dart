/// Domain entity representing a user in the system.
/// This is a pure domain object with no dependencies on external frameworks.
class User {
  final String id;
  final String email;
  final bool isAdmin;

  const User({
    required this.id,
    required this.email,
    required this.isAdmin,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is User &&
        other.id == id &&
        other.email == email &&
        other.isAdmin == isAdmin;
  }

  @override
  int get hashCode => id.hashCode ^ email.hashCode ^ isAdmin.hashCode;

  @override
  String toString() => 'User(id: $id, email: $email, isAdmin: $isAdmin)';
}
