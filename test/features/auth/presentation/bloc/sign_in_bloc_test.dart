import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/entities/sign_in_result.dart';
import 'package:wheelwise/features/auth/domain/entities/social_provider.dart';
import 'package:wheelwise/features/auth/domain/entities/social_sign_in_result.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_in.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_in_with_provider.dart';
import 'package:wheelwise/features/auth/presentation/bloc/sign_in_bloc.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockSignIn signIn;
  late MockSignInWithProvider signInWithProvider;

  const event = SignInSubmitted(
    email: ' ali@example.com ',
    password: 'pw12345678',
  );
  const params = SignInParams(
    email: ' ali@example.com ',
    password: 'pw12345678',
  );

  setUpAll(() {
    registerFallbackValue(params);
    registerFallbackValue(
      const SignInWithProviderParams(SocialProvider.google),
    );
  });

  setUp(() {
    signIn = MockSignIn();
    signInWithProvider = MockSignInWithProvider();
  });

  SignInBloc buildBloc() =>
      SignInBloc(signIn: signIn, signInWithProvider: signInWithProvider);

  for (final provider in SocialProvider.values) {
    final progress = SignInProviderInProgress(provider);
    for (final (result, state) in <(Result<SocialSignInResult>, SignInState)>[
      (const Success(SocialSignInResult.signedIn), const SignInSubmitSuccess()),
      (const Success(SocialSignInResult.cancelled), const SignInInitial()),
      (
        const Success(SocialSignInResult.unavailable),
        SignInProviderUnavailable(provider),
      ),
      (
        const Err(NetworkFailure()),
        SignInProviderFailure(provider, const NetworkFailure()),
      ),
    ]) {
      blocTest<SignInBloc, SignInState>(
        '${provider.name}: $result emits $state',
        setUp: () =>
            when(() => signInWithProvider(any()))
                .thenAnswer((_) async => result),
        build: buildBloc,
        act: (bloc) => bloc.add(SignInProviderRequested(provider)),
        expect: () => [progress, state],
        verify: (_) =>
            verify(() => signInWithProvider(SignInWithProviderParams(provider)))
                .called(1),
      );
    }
  }

  test('initial state is SignInInitial', () {
    expect(buildBloc().state, const SignInInitial());
  });

  blocTest<SignInBloc, SignInState>(
    'emits success when signed in',
    setUp: () =>
        when(() => signIn(any()))
            .thenAnswer((_) async => const Success(SignInResult.signedIn)),
    build: buildBloc,
    act: (bloc) => bloc.add(event),
    expect: () => const [SignInSubmitInProgress(), SignInSubmitSuccess()],
    verify: (_) => verify(() => signIn(params)).called(1),
  );

  blocTest<SignInBloc, SignInState>(
    'emits SignInEmailNotConfirmed with the trimmed email',
    setUp: () => when(() => signIn(any()))
        .thenAnswer((_) async => const Success(SignInResult.emailNotConfirmed)),
    build: buildBloc,
    act: (bloc) => bloc.add(event),
    expect: () => const [
      SignInSubmitInProgress(),
      SignInEmailNotConfirmed('ali@example.com'),
    ],
  );

  blocTest<SignInBloc, SignInState>(
    'emits failure',
    setUp: () =>
        when(() => signIn(any()))
            .thenAnswer((_) async => const Err(AuthenticationFailure())),
    build: buildBloc,
    act: (bloc) => bloc.add(event),
    expect: () => const [
      SignInSubmitInProgress(),
      SignInSubmitFailure(AuthenticationFailure()),
    ],
  );

  test('events and params keep the password out of toString', () {
    expect(event.toString(), isNot(contains('pw12345678')));
    expect(params.toString(), isNot(contains('pw12345678')));
  });
}
