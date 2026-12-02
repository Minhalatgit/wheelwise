import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/auth/domain/entities/auth_user.dart';
import 'package:wheelwise/features/auth/presentation/bloc/auth_bloc.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockWatchAuthUser watchAuthUser;
  late MockSignOut signOut;

  const user = AuthUser(id: 'u1', email: 'ali@example.com');

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() {
    watchAuthUser = MockWatchAuthUser();
    signOut = MockSignOut();
  });

  AuthBloc buildBloc() =>
      AuthBloc(watchAuthUser: watchAuthUser, signOut: signOut);

  test('initial state is AuthInitial with no user', () {
    expect(buildBloc().state, const AuthInitial());
    expect(buildBloc().state.user, isNull);
  });

  group('AuthSubscriptionRequested', () {
    blocTest<AuthBloc, AuthState>(
      'follows the signed-in user',
      setUp: () =>
          when(() => watchAuthUser(any()))
              .thenAnswer((_) => Stream.fromIterable([null, user, null])),
      build: buildBloc,
      act: (bloc) => bloc.add(const AuthSubscriptionRequested()),
      expect: () => const [
        AuthUnauthenticated(),
        AuthAuthenticated(user),
        AuthUnauthenticated(),
      ],
    );

    test('exposes the user on AuthAuthenticated', () {
      expect(const AuthAuthenticated(user).user, user);
    });
  });

  group('AuthSignOutRequested', () {
    blocTest<AuthBloc, AuthState>(
      'emits nothing itself on success (the stream reports it)',
      setUp: () =>
          when(() => signOut(any()))
              .thenAnswer((_) async => const Success<void>(null)),
      build: buildBloc,
      seed: () => const AuthAuthenticated(user),
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      expect: () => const <AuthState>[],
      verify: (_) => verify(() => signOut(const NoParams())).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthSignOutFailure while still signed in',
      setUp: () =>
          when(() => signOut(any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: buildBloc,
      seed: () => const AuthAuthenticated(user),
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      expect: () => const [
        AuthSignOutFailure(user: user, failure: NetworkFailure()),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'ignores a failure once already signed out',
      setUp: () =>
          when(() => signOut(any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: buildBloc,
      seed: () => const AuthUnauthenticated(),
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      expect: () => const <AuthState>[],
    );
  });
}
