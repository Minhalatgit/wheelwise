import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/entities/sign_in_result.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_in.dart';
import 'package:wheelwise/features/auth/presentation/bloc/sign_in_bloc.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockSignIn signIn;

  const event = SignInSubmitted(
    email: ' ali@example.com ',
    password: 'pw12345678',
  );
  const params = SignInParams(
    email: ' ali@example.com ',
    password: 'pw12345678',
  );

  setUpAll(() => registerFallbackValue(params));

  setUp(() => signIn = MockSignIn());

  SignInBloc buildBloc() => SignInBloc(signIn: signIn);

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
