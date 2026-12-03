part of 'sign_up_bloc.dart';

sealed class SignUpEvent extends Equatable {
  const SignUpEvent();

  @override
  List<Object?> get props => [];
}

final class SignUpSubmitted extends SignUpEvent {
  const SignUpSubmitted({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    required this.acceptedTerms,
  });

  final String fullName;
  final String email;
  final String? phone;
  final String password;
  final bool acceptedTerms;

  /// Keeps the password out of `toString()` (and so out of logs).
  @override
  bool get stringify => false;

  @override
  List<Object?> get props => [fullName, email, phone, password, acceptedTerms];
}
