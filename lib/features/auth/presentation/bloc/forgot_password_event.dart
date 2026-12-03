part of 'forgot_password_bloc.dart';

sealed class ForgotPasswordEvent extends Equatable {
  const ForgotPasswordEvent();

  @override
  List<Object?> get props => [];
}

/// Step 1: the user asked for a code to be sent to [email].
final class ForgotPasswordEmailSubmitted extends ForgotPasswordEvent {
  const ForgotPasswordEmailSubmitted(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

/// Step 2: the user entered the emailed [code].
final class ForgotPasswordCodeSubmitted extends ForgotPasswordEvent {
  const ForgotPasswordCodeSubmitted(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}

/// Step 2: the user tapped "Resend code".
final class ForgotPasswordResendRequested extends ForgotPasswordEvent {
  const ForgotPasswordResendRequested();
}

/// Step 3: the user chose a new [password].
final class ForgotPasswordNewPasswordSubmitted extends ForgotPasswordEvent {
  const ForgotPasswordNewPasswordSubmitted(this.password);

  final String password;

  /// Keeps the password out of `toString()` (and so out of logs).
  @override
  bool get stringify => false;

  @override
  List<Object?> get props => [password];
}

/// The user pressed back on the code step.
final class ForgotPasswordBackPressed extends ForgotPasswordEvent {
  const ForgotPasswordBackPressed();
}
