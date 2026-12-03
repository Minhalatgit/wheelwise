part of 'verify_email_bloc.dart';

sealed class VerifyEmailEvent extends Equatable {
  const VerifyEmailEvent();

  @override
  List<Object?> get props => [];
}

final class VerifyEmailSubmitted extends VerifyEmailEvent {
  const VerifyEmailSubmitted({required this.email, required this.code});

  final String email;
  final String code;

  @override
  List<Object?> get props => [email, code];
}

/// The user tapped "Resend code".
final class VerifyEmailResendRequested extends VerifyEmailEvent {
  const VerifyEmailResendRequested(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}
