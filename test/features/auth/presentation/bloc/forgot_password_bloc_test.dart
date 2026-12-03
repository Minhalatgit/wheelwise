import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/auth/domain/usecases/reset_password.dart';
import 'package:wheelwise/features/auth/domain/usecases/send_password_reset_code.dart';
import 'package:wheelwise/features/auth/domain/usecases/verify_password_reset_code.dart';
import 'package:wheelwise/features/auth/presentation/bloc/forgot_password_bloc.dart';

import '../../../../helpers/mocks/auth_mocks.dart';

void main() {
  late MockSendPasswordResetCode sendCode;
  late MockVerifyPasswordResetCode verifyCode;
  late MockResetPassword resetPassword;

  const email = 'ali@example.com';
  const codeStep = ForgotPasswordReady(
    step: ForgotPasswordStep.code,
    email: email,
  );
  const newPasswordStep = ForgotPasswordReady(
    step: ForgotPasswordStep.newPassword,
    email: email,
  );

  setUpAll(() {
    registerFallbackValue(const SendPasswordResetCodeParams(''));
    registerFallbackValue(
      const VerifyPasswordResetCodeParams(email: '', code: ''),
    );
    registerFallbackValue(const ResetPasswordParams(''));
  });

  setUp(() {
    sendCode = MockSendPasswordResetCode();
    verifyCode = MockVerifyPasswordResetCode();
    resetPassword = MockResetPassword();
  });

  ForgotPasswordBloc buildBloc() => ForgotPasswordBloc(
    sendPasswordResetCode: sendCode,
    verifyPasswordResetCode: verifyCode,
    resetPassword: resetPassword,
  );

  test('starts on the email step with no email', () {
    final state = buildBloc().state;
    expect(state, const ForgotPasswordInitial());
    expect(state.step, ForgotPasswordStep.email);
    expect(state.email, isEmpty);
  });

  group('ForgotPasswordEmailSubmitted', () {
    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      'sends the code and moves to the code step',
      setUp: () =>
          when(() => sendCode(any()))
              .thenAnswer((_) async => const Success<void>(null)),
      build: buildBloc,
      act: (bloc) => bloc.add(const ForgotPasswordEmailSubmitted(' $email ')),
      expect: () => const [
        ForgotPasswordSubmitInProgress(
          step: ForgotPasswordStep.email,
          email: email,
        ),
        codeStep,
      ],
      verify: (_) =>
          verify(() => sendCode(const SendPasswordResetCodeParams(email)))
              .called(1),
    );

    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      'stays on the email step when sending fails',
      setUp: () =>
          when(() => sendCode(any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: buildBloc,
      act: (bloc) => bloc.add(const ForgotPasswordEmailSubmitted(email)),
      expect: () => const [
        ForgotPasswordSubmitInProgress(
          step: ForgotPasswordStep.email,
          email: email,
        ),
        ForgotPasswordSubmitFailure(
          step: ForgotPasswordStep.email,
          email: email,
          failure: NetworkFailure(),
        ),
      ],
    );
  });

  group('ForgotPasswordCodeSubmitted', () {
    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      'verifies the code and moves to the new password step',
      setUp: () =>
          when(() => verifyCode(any()))
              .thenAnswer((_) async => const Success<void>(null)),
      build: buildBloc,
      seed: () => codeStep,
      act: (bloc) => bloc.add(const ForgotPasswordCodeSubmitted('123456')),
      expect: () => const [
        ForgotPasswordSubmitInProgress(
          step: ForgotPasswordStep.code,
          email: email,
        ),
        newPasswordStep,
      ],
      verify: (_) => verify(
        () => verifyCode(
          const VerifyPasswordResetCodeParams(email: email, code: '123456'),
        ),
      ).called(1),
    );

    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      'stays on the code step when the code is rejected',
      setUp: () =>
          when(() => verifyCode(any()))
              .thenAnswer((_) async => const Err(AuthenticationFailure())),
      build: buildBloc,
      seed: () => codeStep,
      act: (bloc) => bloc.add(const ForgotPasswordCodeSubmitted('000000')),
      expect: () => const [
        ForgotPasswordSubmitInProgress(
          step: ForgotPasswordStep.code,
          email: email,
        ),
        ForgotPasswordSubmitFailure(
          step: ForgotPasswordStep.code,
          email: email,
          failure: AuthenticationFailure(),
        ),
      ],
    );
  });

  group('ForgotPasswordResendRequested', () {
    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      'sends a new code to the same email',
      setUp: () =>
          when(() => sendCode(any()))
              .thenAnswer((_) async => const Success<void>(null)),
      build: buildBloc,
      seed: () => codeStep,
      act: (bloc) => bloc.add(const ForgotPasswordResendRequested()),
      expect: () => const [
        ForgotPasswordResendInProgress(email),
        ForgotPasswordResendSuccess(email),
      ],
      verify: (_) =>
          verify(() => sendCode(const SendPasswordResetCodeParams(email)))
              .called(1),
    );

    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      'emits a resend failure on the code step',
      setUp: () =>
          when(() => sendCode(any()))
              .thenAnswer((_) async => const Err(ServerFailure())),
      build: buildBloc,
      seed: () => codeStep,
      act: (bloc) => bloc.add(const ForgotPasswordResendRequested()),
      expect: () => const [
        ForgotPasswordResendInProgress(email),
        ForgotPasswordResendFailure(email: email, failure: ServerFailure()),
      ],
      verify: (bloc) => expect(bloc.state.step, ForgotPasswordStep.code),
    );
  });

  group('ForgotPasswordNewPasswordSubmitted', () {
    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      'resets the password and finishes',
      setUp: () =>
          when(() => resetPassword(any()))
              .thenAnswer((_) async => const Success<void>(null)),
      build: buildBloc,
      seed: () => newPasswordStep,
      act: (bloc) =>
          bloc.add(const ForgotPasswordNewPasswordSubmitted('newpass12')),
      expect: () => const [
        ForgotPasswordSubmitInProgress(
          step: ForgotPasswordStep.newPassword,
          email: email,
        ),
        ForgotPasswordSuccess(email),
      ],
      verify: (_) =>
          verify(() => resetPassword(const ResetPasswordParams('newpass12')))
              .called(1),
    );

    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      'stays on the new password step when the update fails',
      setUp: () =>
          when(() => resetPassword(any()))
              .thenAnswer((_) async => const Err(AuthenticationFailure())),
      build: buildBloc,
      seed: () => newPasswordStep,
      act: (bloc) =>
          bloc.add(const ForgotPasswordNewPasswordSubmitted('newpass12')),
      expect: () => const [
        ForgotPasswordSubmitInProgress(
          step: ForgotPasswordStep.newPassword,
          email: email,
        ),
        ForgotPasswordSubmitFailure(
          step: ForgotPasswordStep.newPassword,
          email: email,
          failure: AuthenticationFailure(),
        ),
      ],
    );
  });

  group('ForgotPasswordBackPressed', () {
    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      'goes from the code step back to the email step, keeping the email',
      build: buildBloc,
      seed: () => const ForgotPasswordResendFailure(
        email: email,
        failure: ServerFailure(),
      ),
      act: (bloc) => bloc.add(const ForgotPasswordBackPressed()),
      expect: () => const [
        ForgotPasswordReady(step: ForgotPasswordStep.email, email: email),
      ],
    );

    blocTest<ForgotPasswordBloc, ForgotPasswordState>(
      'does nothing on other steps',
      build: buildBloc,
      seed: () => newPasswordStep,
      act: (bloc) => bloc.add(const ForgotPasswordBackPressed()),
      expect: () => const <ForgotPasswordState>[],
    );
  });
}
