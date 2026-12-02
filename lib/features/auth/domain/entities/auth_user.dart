import 'package:equatable/equatable.dart';

/// The signed-in user, as far as authentication is concerned. Profile data
/// (name, phone, avatar) belongs to the profile feature.
final class AuthUser extends Equatable {
  const AuthUser({required this.id, required this.email});

  final String id;
  final String email;

  @override
  List<Object?> get props => [id, email];
}
