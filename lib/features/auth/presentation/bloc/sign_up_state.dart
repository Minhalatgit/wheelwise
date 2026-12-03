part of 'sign_up_bloc.dart';

sealed class SignUpState extends Equatable {
  const SignUpState();

  @override
  List<Object?> get props => [];
}

final class SignUpInitial extends SignUpState {
  const SignUpInitial();
}

final class SignUpSubmitInProgress extends SignUpState {
  const SignUpSubmitInProgress();
}

/// The account was created and a code was emailed to [email].
final class SignUpSubmitSuccess extends SignUpState {
  const SignUpSubmitSuccess(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

final class SignUpSubmitFailure extends SignUpState {
  const SignUpSubmitFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
