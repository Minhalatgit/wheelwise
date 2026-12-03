import 'package:equatable/equatable.dart';

import '../../domain/entities/auth_user.dart';

/// The parts of a Supabase auth user (`User.toJson()`) the app uses.
final class AuthUserModel extends Equatable {
  const AuthUserModel({required this.id, required this.email});

  /// Accounts always have an email in this app; a missing one is read as
  /// empty rather than failing.
  factory AuthUserModel.fromJson(Map<String, dynamic> json) => AuthUserModel(
    id: json['id'] as String,
    email: json['email'] as String? ?? '',
  );

  final String id;
  final String email;

  Map<String, dynamic> toJson() => {'id': id, 'email': email};

  AuthUser toEntity() => AuthUser(id: id, email: email);

  @override
  List<Object?> get props => [id, email];
}
