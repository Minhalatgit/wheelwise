part of 'sign_in_bloc.dart';

sealed class SignInState extends Equatable {
  const SignInState();

  @override
  List<Object?> get props => [];
}

final class SignInInitial extends SignInState {
  const SignInInitial();
}

final class SignInSubmitInProgress extends SignInState {
  const SignInSubmitInProgress();
}

final class SignInSubmitSuccess extends SignInState {
  const SignInSubmitSuccess();
}

/// The password was right but [email] isn't verified yet; a new code was
/// sent to it.
final class SignInEmailNotConfirmed extends SignInState {
  const SignInEmailNotConfirmed(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

final class SignInSubmitFailure extends SignInState {
  const SignInSubmitFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
