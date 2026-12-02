part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following the signed-in user. Added once, at app start.
final class AuthSubscriptionRequested extends AuthEvent {
  const AuthSubscriptionRequested();
}

/// The user tapped Log out.
final class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}
