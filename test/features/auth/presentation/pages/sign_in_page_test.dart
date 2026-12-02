import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/features/auth/presentation/bloc/sign_in_bloc.dart';
import 'package:wheelwise/features/auth/presentation/pages/sign_in_page.dart';

import '../../../../helpers/mocks/auth_mocks.dart';
import 'page_harness.dart';

void main() {
  late MockSignInBloc bloc;

  setUpAll(
    () => registerFallbackValue(const SignInSubmitted(email: '', password: '')),
  );

  setUp(() {
    bloc = MockSignInBloc();
    when(() => bloc.state).thenReturn(const SignInInitial());
  });

  Future<void> pump(WidgetTester tester, {ThemeData? theme}) =>
      pumpAuthPage<SignInBloc>(
        tester,
        bloc: bloc,
        page: const SignInPage(),
        theme: theme,
      );

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> fillValidForm(WidgetTester tester) async {
    await tester.enterText(field('Email'), 'ali@example.com');
    await tester.enterText(field('Password'), 'secret12');
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  for (final (name, theme) in themes) {
    testWidgets('shows the sign in form ($name)', (tester) async {
      await pump(tester, theme: theme);

      expect(find.text('Wheelwise'), findsOneWidget);
      expect(field('Email'), findsOneWidget);
      expect(field('Password'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows inline errors and sends nothing when empty', (
    tester,
  ) async {
    await pump(tester);

    await tapText(tester, 'Sign in');

    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('rejects an invalid email', (tester) async {
    await pump(tester);
    await tester.enterText(field('Email'), 'not-an-email');
    await tester.enterText(field('Password'), 'secret12');

    await tapText(tester, 'Sign in');

    expect(find.text('Enter a valid email address'), findsOneWidget);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('submits email and password', (tester) async {
    await pump(tester);
    await fillValidForm(tester);

    await tapText(tester, 'Sign in');

    verify(
      () => bloc.add(
        const SignInSubmitted(email: 'ali@example.com', password: 'secret12'),
      ),
    ).called(1);
  });

  testWidgets('shows a spinner while signing in', (tester) async {
    when(() => bloc.state).thenReturn(const SignInSubmitInProgress());
    await pump(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Sign in'), findsNothing);
  });

  testWidgets('shows "incorrect email or password" when rejected', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(const SignInSubmitFailure(AuthenticationFailure())),
      initialState: const SignInInitial(),
    );
    await pump(tester);
    await tester.pump();

    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });

  testWidgets('shows the usual message for other failures', (tester) async {
    whenListen(
      bloc,
      Stream.value(const SignInSubmitFailure(NetworkFailure())),
      initialState: const SignInInitial(),
    );
    await pump(tester);
    await tester.pump();

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
  });

  testWidgets('opens verify email when the email is not confirmed', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(const SignInEmailNotConfirmed('ali@example.com')),
      initialState: const SignInInitial(),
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

  testWidgets('Continue with Google shows "coming soon"', (tester) async {
    await pump(tester);

    await tapText(tester, 'Continue with Google');

    expect(find.text('Coming soon'), findsOneWidget);
  });

  testWidgets('Forgot password? passes on the typed email', (tester) async {
    await pump(tester);
    await tester.enterText(field('Email'), 'ali@example.com');

    await tapText(tester, 'Forgot password?');

    expect(
      find.text(
        routeStub(AppRouteNames.forgotPassword, {
          AppRouteParams.email: 'ali@example.com',
        }),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Create account opens sign up', (tester) async {
    await pump(tester);

    await tapText(tester, 'Create account');

    expect(find.text(routeStub(AppRouteNames.signUp)), findsOneWidget);
  });

  testWidgets('toggles password visibility', (tester) async {
    await pump(tester);
    bool obscured() => tester
        .widget<EditableText>(
          find.descendant(
            of: field('Password'),
            matching: find.byType(EditableText),
          ),
        )
        .obscureText;

    expect(obscured(), isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(obscured(), isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });
}
