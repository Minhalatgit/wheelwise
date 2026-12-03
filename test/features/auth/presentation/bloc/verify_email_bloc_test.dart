import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/usecases/resend_sign_up_code.dart';
import 'package:wheelwise/features/auth/domain/usecases/verify_email.dart';
import 'package:wheelwise/features/auth/presentation/bloc/verify_email_bloc.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockVerifyEmail verifyEmail;
  late MockResendSignUpCode resendSignUpCode;

  const email = 'ali@example.com';

  setUpAll(() {
    registerFallbackValue(const VerifyEmailParams(email: '', code: ''));
    registerFallbackValue(const ResendSignUpCodeParams(''));
  });

  setUp(() {
    verifyEmail = MockVerifyEmail();
    resendSignUpCode = MockResendSignUpCode();
  });

  VerifyEmailBloc buildBloc() => VerifyEmailBloc(
    verifyEmail: verifyEmail,
    resendSignUpCode: resendSignUpCode,
  );

  test('initial state is VerifyEmailInitial', () {
    expect(buildBloc().state, const VerifyEmailInitial());
  });

  group('VerifyEmailSubmitted', () {
    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'emits success when the code is right',
      setUp: () =>
          when(() => verifyEmail(any()))
              .thenAnswer((_) async => const Success<void>(null)),
      build: buildBloc,
      act: (bloc) =>
          bloc.add(const VerifyEmailSubmitted(email: email, code: '123456')),
      expect: () => const [
        VerifyEmailSubmitInProgress(),
        VerifyEmailSubmitSuccess(),
      ],
      verify: (_) => verify(
        () =>
            verifyEmail(const VerifyEmailParams(email: email, code: '123456')),
      ).called(1),
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'emits failure when the code is rejected',
      setUp: () =>
          when(() => verifyEmail(any()))
              .thenAnswer((_) async => const Err(AuthenticationFailure())),
      build: buildBloc,
      act: (bloc) =>
          bloc.add(const VerifyEmailSubmitted(email: email, code: '000000')),
      expect: () => const [
        VerifyEmailSubmitInProgress(),
        VerifyEmailSubmitFailure(AuthenticationFailure()),
      ],
    );
  });

  group('VerifyEmailResendRequested', () {
    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'emits success when a new code is sent',
      setUp: () =>
          when(() => resendSignUpCode(any()))
              .thenAnswer((_) async => const Success<void>(null)),
      build: buildBloc,
      act: (bloc) => bloc.add(const VerifyEmailResendRequested(email)),
      expect: () => const [
        VerifyEmailResendInProgress(),
        VerifyEmailResendSuccess(),
      ],
      verify: (_) =>
          verify(() => resendSignUpCode(const ResendSignUpCodeParams(email)))
              .called(1),
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'emits failure when sending fails',
      setUp: () =>
          when(() => resendSignUpCode(any()))
              .thenAnswer((_) async => const Err(ServerFailure())),
      build: buildBloc,
      act: (bloc) => bloc.add(const VerifyEmailResendRequested(email)),
      expect: () => const [
        VerifyEmailResendInProgress(),
        VerifyEmailResendFailure(ServerFailure()),
      ],
    );
  });
}
