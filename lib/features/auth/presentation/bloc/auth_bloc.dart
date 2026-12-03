import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/usecases/sign_out.dart';
import '../../domain/usecases/watch_auth_user.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// App-wide sign-in state. Provided at the app root and drives the router's
/// redirect.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this._watchAuthUser, required this._signOut})
    : super(const AuthInitial()) {
    on<AuthSubscriptionRequested>(
      _onSubscriptionRequested,
      transformer: restartable(),
    );
    on<AuthSignOutRequested>(_onSignOutRequested, transformer: droppable());
  }

  final WatchAuthUser _watchAuthUser;
  final SignOut _signOut;

  Future<void> _onSubscriptionRequested(
    AuthSubscriptionRequested event,
    Emitter<AuthState> emit,
  ) => emit.forEach(
    _watchAuthUser(const NoParams()),
    onData: (user) => switch (user) {
      null => const AuthUnauthenticated(),
      final user => AuthAuthenticated(user),
    },
  );

  /// On success the auth stream reports the sign-out. A failure only matters
  /// while the user still counts as signed in.
  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    final result = await _signOut(const NoParams());
    switch (result) {
      case Success():
        break;
      case Err(:final failure):
        if (state case AuthAuthenticated(:final user)) {
          emit(AuthSignOutFailure(user: user, failure: failure));
        }
    }
  }
}
