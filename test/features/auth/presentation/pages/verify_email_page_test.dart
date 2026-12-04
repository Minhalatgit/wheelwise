import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/features/auth/presentation/bloc/verify_email_bloc.dart';
import 'package:wheelwise/features/auth/presentation/pages/verify_email_page.dart';

import '../../../../helpers/mocks/auth_mocks.dart';
import 'page_harness.dart';

import 'package:wheelwise/features/auth/presentation/widgets/otp_code_field.dart';

void main() {
  late MockVerifyEmailBloc bloc;

  const email = 'ali@example.com';

  setUpAll(() => registerFallbackValue(const VerifyEmailResendRequested('')));

  setUp(() {
    bloc = MockVerifyEmailBloc();
    when(() => bloc.state).thenReturn(const VerifyEmailInitial());
  });

  Future<void> pump(WidgetTester tester, {ThemeData? theme}) =>
      pumpAuthPage<VerifyEmailBloc>(
        tester,
        bloc: bloc,
        page: const VerifyEmailPage(email: email),
        theme: theme,
      );

  Future<void> listen(WidgetTester tester, VerifyEmailState state) async {
    whenListen(
      bloc,
      Stream.value(state),
      initialState: const VerifyEmailInitial(),
    );
    await pump(tester);
    await tester.pump();
  }

  for (final (name, theme) in themes) {
    testWidgets('asks for the code sent to the email ($name)', (tester) async {
      await pump(tester, theme: theme);

      expect(find.text('Verify your email'), findsOneWidget);
      expect(
        find.text('Enter the 6-digit code we sent to ali@example.com.'),
        findsOneWidget,
      );
      expect(find.text('Verify'), findsOneWidget);
      expect(find.text('Resend code in 60s'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('submits as soon as six digits are entered', (tester) async {
    await pump(tester);

    await tester.enterText(find.byType(OtpCodeField), '123456');
    await tester.pump();

    verify(
      () => bloc.add(const VerifyEmailSubmitted(email: email, code: '123456')),
    ).called(1);
  });

  testWidgets('shows an inline error for an incomplete code', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(OtpCodeField), '123');

    await tester.tap(find.text('Verify'));
    await tester.pump();

    expect(find.text('Enter the 6-digit code'), findsOneWidget);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('allows resending after the cooldown', (tester) async {
    await pump(tester);

    await tester.pump(const Duration(seconds: 60));
    await tester.tap(find.text('Resend code'));
    await tester.pump();

    verify(() => bloc.add(const VerifyEmailResendRequested(email))).called(1);
    expect(find.text('Resend code in 60s'), findsOneWidget);
  });

  testWidgets('shows "wrong or expired" when the code is rejected', (
    tester,
  ) async {
    await listen(
      tester,
      const VerifyEmailSubmitFailure(AuthenticationFailure()),
    );

    expect(find.text('That code is wrong or has expired.'), findsOneWidget);
  });

  testWidgets('confirms success', (tester) async {
    await listen(tester, const VerifyEmailSubmitSuccess());

    expect(find.text('Email verified. Welcome to Wheelwise!'), findsOneWidget);
  });

  testWidgets('confirms a resent code', (tester) async {
    await listen(tester, const VerifyEmailResendSuccess());

    expect(find.text('We sent you a new code.'), findsOneWidget);
  });

  testWidgets('shows the failure when resending fails', (tester) async {
    await listen(tester, const VerifyEmailResendFailure(ServerFailure()));

    expect(
      find.text('Something went wrong on our side. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('shows a spinner while verifying', (tester) async {
    when(() => bloc.state).thenReturn(const VerifyEmailSubmitInProgress());
    await pump(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
