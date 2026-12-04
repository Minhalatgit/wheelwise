import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/features/auth/presentation/bloc/forgot_password_bloc.dart';
import 'package:wheelwise/features/auth/presentation/pages/forgot_password_page.dart';

import '../../../../helpers/mocks/auth_mocks.dart';
import 'page_harness.dart';

import 'package:wheelwise/features/auth/presentation/widgets/otp_code_field.dart';

import '../../../../helpers/keyboard.dart';

void main() {
  late MockForgotPasswordBloc bloc;

  const email = 'ali@example.com';
  const codeStep = ForgotPasswordReady(
    step: ForgotPasswordStep.code,
    email: email,
  );
  const newPasswordStep = ForgotPasswordReady(
    step: ForgotPasswordStep.newPassword,
    email: email,
  );

  setUpAll(() => registerFallbackValue(const ForgotPasswordBackPressed()));

  setUp(() {
    bloc = MockForgotPasswordBloc();
    when(() => bloc.state).thenReturn(const ForgotPasswordInitial());
  });

  Future<void> pump(
    WidgetTester tester, {
    ForgotPasswordState? state,
    ThemeData? theme,
  }) {
    if (state != null) when(() => bloc.state).thenReturn(state);
    return pumpAuthPage<ForgotPasswordBloc>(
      tester,
      bloc: bloc,
      page: const ForgotPasswordPage(initialEmail: email),
      theme: theme,
    );
  }

  Future<void> listen(
    WidgetTester tester,
    ForgotPasswordState state, {
    ForgotPasswordState initial = codeStep,
  }) async {
    whenListen(bloc, Stream.value(state), initialState: initial);
    await pump(tester);
    await tester.pump();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  for (final (name, theme) in themes) {
    testWidgets('step 1 asks for the email, pre-filled ($name)', (
      tester,
    ) async {
      await pump(tester, theme: theme);

      expect(
        find.text(
          "Enter your account email and we'll send you a 6-digit code.",
        ),
        findsOneWidget,
      );
      expect(find.text(email), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('step 2 asks for the code ($name)', (tester) async {
      await pump(tester, state: codeStep, theme: theme);

      expect(
        find.text('Enter the 6-digit code we sent to ali@example.com.'),
        findsOneWidget,
      );
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Resend code in 60s'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('step 3 asks for the new password ($name)', (tester) async {
      await pump(tester, state: newPasswordStep, theme: theme);

      expect(field('New password'), findsOneWidget);
      expect(field('Confirm new password'), findsOneWidget);
      expect(find.text('Save password'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('step 1 sends the code', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Send code'));
    await tester.pump();

    verify(() => bloc.add(const ForgotPasswordEmailSubmitted(email))).called(1);
  });

  testWidgets('step 1 back returns to sign in', (tester) async {
    await pump(tester);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text(routeStub(AppRouteNames.signIn)), findsOneWidget);
  });

  testWidgets('step 2 submits six digits', (tester) async {
    await pump(tester, state: codeStep);

    await tester.enterText(find.byType(OtpCodeField), '654321');
    await tester.pump();

    verify(() => bloc.add(const ForgotPasswordCodeSubmitted('654321')))
        .called(1);
  });

  testWidgets('step 2 back returns to step 1', (tester) async {
    await pump(tester, state: codeStep);

    await tester.tap(find.byType(BackButton));
    await tester.pump();

    verify(() => bloc.add(const ForgotPasswordBackPressed())).called(1);
  });

  testWidgets('system back on step 2 also returns to step 1', (tester) async {
    await pump(tester, state: codeStep);

    await tester.binding.handlePopRoute();
    await tester.pump();

    verify(() => bloc.add(const ForgotPasswordBackPressed())).called(1);
  });

  testWidgets('step 2 resends the code after the cooldown', (tester) async {
    await pump(tester, state: codeStep);

    await tester.pump(const Duration(seconds: 60));
    await tester.tap(find.text('Resend code'));
    await tester.pump();

    verify(() => bloc.add(const ForgotPasswordResendRequested())).called(1);
  });

  testWidgets('step 3 checks that both passwords match', (tester) async {
    await pump(tester, state: newPasswordStep);
    await tester.enterText(field('New password'), 'newpass12');
    await tester.enterText(field('Confirm new password'), 'newpass13');

    await tester.tap(find.text('Save password'));
    await tester.pump();

    expect(find.text("Passwords don't match"), findsOneWidget);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('step 3 saves the new password', (tester) async {
    await pump(tester, state: newPasswordStep);
    await tester.enterText(field('New password'), 'newpass12');
    await tester.enterText(field('Confirm new password'), 'newpass12');

    await tester.tap(find.text('Save password'));
    await tester.pump();

    verify(
      () => bloc.add(const ForgotPasswordNewPasswordSubmitted('newpass12')),
    ).called(1);
  });

  testWidgets('shows "wrong or expired" when the code is rejected', (
    tester,
  ) async {
    await listen(
      tester,
      const ForgotPasswordSubmitFailure(
        step: ForgotPasswordStep.code,
        email: email,
        failure: AuthenticationFailure(),
      ),
    );

    expect(find.text('That code is wrong or has expired.'), findsOneWidget);
  });

  testWidgets('explains a rejected new password', (tester) async {
    await listen(
      tester,
      const ForgotPasswordSubmitFailure(
        step: ForgotPasswordStep.newPassword,
        email: email,
        failure: AuthenticationFailure(),
      ),
      initial: newPasswordStep,
    );

    expect(
      find.text(
        "We couldn't update your password. Choose one you haven't used before.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('confirms a resent code', (tester) async {
    await listen(tester, const ForgotPasswordResendSuccess(email));

    expect(find.text('We sent you a new code.'), findsOneWidget);
  });

  testWidgets('shows the failure when resending fails', (tester) async {
    await listen(
      tester,
      const ForgotPasswordResendFailure(
        email: email,
        failure: NetworkFailure(),
      ),
    );

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
  });

  testWidgets('returns to sign in with a snackbar when done', (tester) async {
    await listen(
      tester,
      const ForgotPasswordSuccess(email),
      initial: newPasswordStep,
    );
    await tester.pumpAndSettle();

    expect(find.text(routeStub(AppRouteNames.signIn)), findsOneWidget);
    expect(
      find.text('Password updated. Sign in with your new password.'),
      findsOneWidget,
    );
  });

  testWidgets('keyboard "Next" skips the show password button', (tester) async {
    await pump(tester, state: newPasswordStep);

    await pressKeyboardAction(
      tester,
      field('New password'),
      TextInputAction.next,
    );

    expect(hasFocus(tester, field('Confirm new password')), isTrue);
  });
}
