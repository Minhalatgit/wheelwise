part of 'verify_email_bloc.dart';

sealed class VerifyEmailState extends Equatable {
  const VerifyEmailState();

  @override
  List<Object?> get props => [];
}

final class VerifyEmailInitial extends VerifyEmailState {
  const VerifyEmailInitial();
}

final class VerifyEmailSubmitInProgress extends VerifyEmailState {
  const VerifyEmailSubmitInProgress();
}

final class VerifyEmailSubmitSuccess extends VerifyEmailState {
  const VerifyEmailSubmitSuccess();
}

final class VerifyEmailSubmitFailure extends VerifyEmailState {
  const VerifyEmailSubmitFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

final class VerifyEmailResendInProgress extends VerifyEmailState {
  const VerifyEmailResendInProgress();
}

final class VerifyEmailResendSuccess extends VerifyEmailState {
  const VerifyEmailResendSuccess();
}

final class VerifyEmailResendFailure extends VerifyEmailState {
  const VerifyEmailResendFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
