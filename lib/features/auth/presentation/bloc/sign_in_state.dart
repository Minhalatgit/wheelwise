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

final class SignInProviderInProgress extends SignInState {
  const SignInProviderInProgress(this.provider);

  final SocialProvider provider;

  @override
  List<Object?> get props => [provider];
}

/// [provider] isn't set up or supported on this build or device.
final class SignInProviderUnavailable extends SignInState {
  const SignInProviderUnavailable(this.provider);

  final SocialProvider provider;

  @override
  List<Object?> get props => [provider];
}

final class SignInProviderFailure extends SignInState {
  const SignInProviderFailure(this.provider, this.failure);

  final SocialProvider provider;
  final Failure failure;

  @override
  List<Object?> get props => [provider, failure];
}
