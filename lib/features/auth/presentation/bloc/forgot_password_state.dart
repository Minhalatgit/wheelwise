part of 'forgot_password_bloc.dart';

/// The flow's steps, in order.
enum ForgotPasswordStep { email, code, newPassword }

/// Every state says which [step] to show and the [email] being reset
/// (empty before step 1 is submitted).
sealed class ForgotPasswordState extends Equatable {
  const ForgotPasswordState({required this.step, required this.email});

  final ForgotPasswordStep step;
  final String email;

  @override
  List<Object?> get props => [step, email];
}

final class ForgotPasswordInitial extends ForgotPasswordState {
  const ForgotPasswordInitial()
    : super(step: ForgotPasswordStep.email, email: '');
}

/// Waiting for the user's input on [step].
final class ForgotPasswordReady extends ForgotPasswordState {
  const ForgotPasswordReady({required super.step, required super.email});
}

final class ForgotPasswordSubmitInProgress extends ForgotPasswordState {
  const ForgotPasswordSubmitInProgress({
    required super.step,
    required super.email,
  });
}

/// Submitting [step] failed; the user stays on it.
final class ForgotPasswordSubmitFailure extends ForgotPasswordState {
  const ForgotPasswordSubmitFailure({
    required super.step,
    required super.email,
    required this.failure,
  });

  final Failure failure;

  @override
  List<Object?> get props => [step, email, failure];
}

final class ForgotPasswordResendInProgress extends ForgotPasswordState {
  const ForgotPasswordResendInProgress(String email)
    : super(step: ForgotPasswordStep.code, email: email);
}

final class ForgotPasswordResendSuccess extends ForgotPasswordState {
  const ForgotPasswordResendSuccess(String email)
    : super(step: ForgotPasswordStep.code, email: email);
}

final class ForgotPasswordResendFailure extends ForgotPasswordState {
  const ForgotPasswordResendFailure({
    required super.email,
    required this.failure,
  }) : super(step: ForgotPasswordStep.code);

  final Failure failure;

  @override
  List<Object?> get props => [step, email, failure];
}

/// The password was changed and the user signed out; they sign in again.
final class ForgotPasswordSuccess extends ForgotPasswordState {
  const ForgotPasswordSuccess(String email)
    : super(step: ForgotPasswordStep.newPassword, email: email);
}
