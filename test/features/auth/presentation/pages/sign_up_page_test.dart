import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wheelwise/core/links/domain/entities/app_link.dart';
import 'package:wheelwise/core/links/presentation/bloc/link_bloc.dart';

import '../../../../helpers/mocks/link_mocks.dart';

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
import '../../../../helpers/keyboard.dart';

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

  late MockLinkBloc links;

  setUp(() {
    links = MockLinkBloc();
    when(() => links.state).thenReturn(const LinkIdle());
    bloc = MockSignUpBloc();
    when(() => bloc.state).thenReturn(const SignUpInitial());
  });

  Future<void> pump(WidgetTester tester, {ThemeData? theme}) =>
      pumpAuthPage<SignUpBloc>(
        tester,
        bloc: bloc,
        page: BlocProvider<LinkBloc>.value(
          value: links,
          child: const SignUpPage(),
        ),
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

  testWidgets('Terms and Privacy Policy links open their pages', (
    tester,
  ) async {
    await pump(tester);

    await tapText(tester, 'Terms');
    verify(() => links.add(const LinkOpened(AppLink.terms))).called(1);

    await tapText(tester, 'Privacy Policy');
    verify(() => links.add(const LinkOpened(AppLink.privacyPolicy))).called(1);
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

  testWidgets('keyboard "Next" walks the fields, "Done" closes it', (
    tester,
  ) async {
    await pump(tester);

    for (final (from, to) in [
      ('Full name', 'Email'),
      ('Email', 'Phone (optional)'),
      ('Phone (optional)', 'Password'),
    ]) {
      await pressKeyboardAction(tester, field(from), TextInputAction.next);
      expect(hasFocus(tester, field(to)), isTrue, reason: '$from -> $to');
    }
    await pressKeyboardAction(tester, field('Password'), TextInputAction.done);

    expect(tester.testTextInput.isVisible, isFalse);
  });

  for (final (name, theme) in themes) {
    testWidgets('keeps the terms compact with 48px tap targets ($name)', (
      tester,
    ) async {
      await pump(tester, theme: theme);
      final label = find.text('I agree to the Terms and Privacy Policy');
      final row = find
          .ancestor(of: label, matching: find.byType(InkWell))
          .first;
      final terms = find.widgetWithText(TextButton, 'Terms');
      final privacy = find.widgetWithText(TextButton, 'Privacy Policy');
      await tester.ensureVisible(terms);

      for (final target in [row, terms, privacy]) {
        final size = tester.getSize(target);
        expect(size.height, greaterThanOrEqualTo(48));
        expect(size.width, greaterThanOrEqualTo(48));
      }
      // Between the label and the link text below it.
      final gap =
          tester.getTopLeft(find.text('Terms')).dy -
          tester.getBottomLeft(label).dy;
      expect(gap, inInclusiveRange(0, 20));
      expect(
        tester.getTopLeft(find.text('Terms')).dx,
        tester.getTopLeft(label).dx,
      );
    });
  }

  testWidgets('the terms checkbox itself toggles too', (tester) async {
    await pump(tester);
    await tester.ensureVisible(find.byType(Checkbox));

    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });
}
