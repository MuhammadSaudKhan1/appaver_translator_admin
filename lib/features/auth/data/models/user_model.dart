import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/user.dart';

part 'user_model.g.dart';

/// Data model for User with JSON serialization.
/// Extends the domain entity to add data layer functionality.
@JsonSerializable()
class UserModel extends User {
  const UserModel({
    required super.id,
    required super.email,
    required super.isAdmin,
  });

  /// Creates a UserModel from JSON.
  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);

  /// Converts UserModel to JSON.
  Map<String, dynamic> toJson() => _$UserModelToJson(this);

  /// Creates a UserModel from a domain User entity.
  factory UserModel.fromEntity(User user) {
    return UserModel(
      id: user.id,
      email: user.email,
      isAdmin: user.isAdmin,
    );
  }

  /// Converts UserModel to domain User entity.
  User toEntity() {
    return User(
      id: id,
      email: email,
      isAdmin: isAdmin,
    );
  }
}
