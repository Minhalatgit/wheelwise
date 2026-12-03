part of 'sign_in_bloc.dart';

sealed class SignInEvent extends Equatable {
  const SignInEvent();

  @override
  List<Object?> get props => [];
}

final class SignInSubmitted extends SignInEvent {
  const SignInSubmitted({required this.email, required this.password});

  final String email;
  final String password;

  /// Keeps the password out of `toString()` (and so out of logs).
  @override
  bool get stringify => false;

  @override
  List<Object?> get props => [email, password];
}
