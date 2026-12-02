import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/features/auth/presentation/bloc/sign_up_bloc.dart';
import 'package:wheelwise/features/auth/presentation/pages/sign_up_page.dart';

import '../../../../helpers/mocks/auth_mocks.dart';
import 'page_harness.dart';

void main() {
  late MockSignUpBloc bloc;

  setUpAll(
    () => registerFallbackValue(
      const SignUpSubmitted(
        fullName: '',
        email: '',
        phone: null,
        password: '',
        acceptedTerms: false,
      ),
    ),
  );

  setUp(() {
    bloc = MockSignUpBloc();
    when(() => bloc.state).thenReturn(const SignUpInitial());
  });

  Future<void> pump(WidgetTester tester, {ThemeData? theme}) =>
      pumpAuthPage<SignUpBloc>(
        tester,
        bloc: bloc,
        page: const SignUpPage(),
        theme: theme,
      );

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tapText(WidgetTester tester, String text) async {
    final finder = find.text(text).last;
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> fill(
    WidgetTester tester, {
    String phone = '',
    String password = 'secret12',
  }) async {
    await tester.enterText(field('Full name'), 'Ali Raza');
    await tester.enterText(field('Email'), 'ali@example.com');
    await tester.enterText(field('Phone (optional)'), phone);
    await tester.enterText(field('Password'), password);
  }

  Future<void> tapCreate(WidgetTester tester) async {
    final button = find.widgetWithText(FilledButton, 'Create account');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  for (final (name, theme) in themes) {
    testWidgets('shows the create account form ($name)', (tester) async {
      await pump(tester, theme: theme);

      expect(find.text('Takes less than a minute.'), findsOneWidget);
      expect(field('Full name'), findsOneWidget);
      expect(field('Email'), findsOneWidget);
      expect(field('Phone (optional)'), findsOneWidget);
      expect(field('Password'), findsOneWidget);
      expect(
        find.text('I agree to the Terms and Privacy Policy'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('requires name, email, password and the terms box', (
    tester,
  ) async {
    await pump(tester);

    await tapCreate(tester);

    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(
      find.text('Please agree to the Terms and Privacy Policy to continue'),
      findsOneWidget,
    );
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('rejects a short password and an invalid phone', (tester) async {
    await pump(tester);
    await fill(tester, phone: 'abc', password: 'short');

    await tapCreate(tester);

    expect(find.text('Use at least 8 characters'), findsOneWidget);
    expect(find.text('Enter a valid phone number'), findsOneWidget);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('submits the form once the terms box is ticked', (tester) async {
    await pump(tester);
    await fill(tester, phone: '0300 1234567');
    await tapText(tester, 'I agree to the Terms and Privacy Policy');

    await tapCreate(tester);

    verify(
      () => bloc.add(
        const SignUpSubmitted(
          fullName: 'Ali Raza',
          email: 'ali@example.com',
          phone: '0300 1234567',
          password: 'secret12',
          acceptedTerms: true,
        ),
      ),
    ).called(1);
  });

  testWidgets('Terms and Privacy Policy links show "coming soon"', (
    tester,
  ) async {
    await pump(tester);

    await tapText(tester, 'Terms');
    expect(find.text('Coming soon'), findsOneWidget);

    await tapText(tester, 'Privacy Policy');
    expect(find.text('Coming soon'), findsOneWidget);
  });

  testWidgets('opens verify email after the account is created', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(const SignUpSubmitSuccess('ali@example.com')),
      initialState: const SignUpInitial(),
    );
    await pump(tester);
    await tester.pumpAndSettle();

    expect(
      find.text(
        routeStub(AppRouteNames.verifyEmail, {
          AppRouteParams.email: 'ali@example.com',
        }),
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows a snackbar when Supabase rejects the sign-up', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(const SignUpSubmitFailure(AuthenticationFailure())),
      initialState: const SignUpInitial(),
    );
    await pump(tester);
    await tester.pump();

    expect(
      find.text(
        "We couldn't create your account. This email may already be registered.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows a spinner while creating the account', (tester) async {
    when(() => bloc.state).thenReturn(const SignUpSubmitInProgress());
    await pump(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Sign in goes to sign in when there is nothing to go back to', (
    tester,
  ) async {
    await pump(tester);

    await tapText(tester, 'Sign in');

    expect(find.text(routeStub(AppRouteNames.signIn)), findsOneWidget);
  });
}
