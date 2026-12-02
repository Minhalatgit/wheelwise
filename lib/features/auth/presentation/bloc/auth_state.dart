part of 'auth_bloc.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  /// The signed-in user, or `null` when signed out or not known yet.
  AuthUser? get user => null;

  @override
  List<Object?> get props => [];
}

/// Before the first auth value arrives.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);

  @override
  final AuthUser user;

  @override
  List<Object?> get props => [user];
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// Signing out failed; the user is still signed in as [user].
final class AuthSignOutFailure extends AuthState {
  const AuthSignOutFailure({required this.user, required this.failure});

  @override
  final AuthUser user;
  final Failure failure;

  @override
  List<Object?> get props => [user, failure];
}
