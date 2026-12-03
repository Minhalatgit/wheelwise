import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/usecases/sign_up.dart';
import 'package:wheelwise/features/auth/presentation/bloc/sign_up_bloc.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockSignUp signUp;

  const event = SignUpSubmitted(
    fullName: 'Ali Raza',
    email: ' ali@example.com ',
    phone: '0300 1234567',
    password: 'pw12345678',
    acceptedTerms: true,
  );
  const params = SignUpParams(
    fullName: 'Ali Raza',
    email: ' ali@example.com ',
    phone: '0300 1234567',
    password: 'pw12345678',
    acceptedTerms: true,
  );

  setUpAll(() => registerFallbackValue(params));

  setUp(() => signUp = MockSignUp());

  SignUpBloc buildBloc() => SignUpBloc(signUp: signUp);

  test('initial state is SignUpInitial', () {
    expect(buildBloc().state, const SignUpInitial());
  });

  blocTest<SignUpBloc, SignUpState>(
    'emits success with the trimmed email',
    setUp: () =>
        when(() => signUp(any()))
            .thenAnswer((_) async => const Success<void>(null)),
    build: buildBloc,
    act: (bloc) => bloc.add(event),
    expect: () => const [
      SignUpSubmitInProgress(),
      SignUpSubmitSuccess('ali@example.com'),
    ],
    verify: (_) => verify(() => signUp(params)).called(1),
  );

  blocTest<SignUpBloc, SignUpState>(
    'emits failure',
    setUp: () =>
        when(() => signUp(any()))
            .thenAnswer((_) async => const Err(AuthenticationFailure())),
    build: buildBloc,
    act: (bloc) => bloc.add(event),
    expect: () => const [
      SignUpSubmitInProgress(),
      SignUpSubmitFailure(AuthenticationFailure()),
    ],
  );
}
