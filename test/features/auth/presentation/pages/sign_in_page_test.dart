import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wheelwise/core/links/domain/entities/app_link.dart';
import 'package:wheelwise/core/links/presentation/bloc/link_bloc.dart';

import '../../../../helpers/mocks/link_mocks.dart';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/features/auth/domain/entities/social_provider.dart';
import 'package:wheelwise/features/auth/presentation/bloc/sign_in_bloc.dart';
import 'package:wheelwise/features/auth/presentation/pages/sign_in_page.dart';
import 'package:wheelwise/features/auth/presentation/widgets/terms_notice.dart';

import '../../../../helpers/mocks/auth_mocks.dart';
import 'page_harness.dart';

void main() {
  late MockSignInBloc bloc;

  setUpAll(
    () => registerFallbackValue(const SignInSubmitted(email: '', password: '')),
  );

  late MockLinkBloc links;

  setUp(() {
    links = MockLinkBloc();
    when(() => links.state).thenReturn(const LinkIdle());
    bloc = MockSignInBloc();
    when(() => bloc.state).thenReturn(const SignInInitial());
  });

  Future<void> pump(WidgetTester tester, {ThemeData? theme}) =>
      pumpAuthPage<SignInBloc>(
        tester,
        bloc: bloc,
        page: BlocProvider<LinkBloc>.value(
          value: links,
          child: const SignInPage(),
        ),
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
      expect(find.bySemanticsLabel('Wheelwise logo'), findsOneWidget);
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

  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  final android = TargetPlatformVariant.only(TargetPlatform.android);

  for (final (name, theme) in themes) {
    testWidgets('shows both providers on iOS ($name)', (tester) async {
      await pump(tester, theme: theme);

      expect(find.text('Continue with Google'), findsOneWidget);
      final apple = tester.widget<SignInWithAppleButton>(
        find.byType(SignInWithAppleButton),
      );
      expect(apple.text, 'Sign in with Apple');
      expect(
        apple.style,
        theme.brightness == Brightness.dark
            ? SignInWithAppleButtonStyle.white
            : SignInWithAppleButtonStyle.black,
      );
      expect(tester.takeException(), isNull);
    }, variant: ios);

    testWidgets('has no Apple button on Android ($name)', (tester) async {
      await pump(tester, theme: theme);

      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.byType(SignInWithAppleButton), findsNothing);
      expect(
        find.textContaining('By continuing with Google, you agree'),
        findsOneWidget,
      );
      expect(find.textContaining('Apple'), findsNothing);
      expect(tester.takeException(), isNull);
    }, variant: android);
  }

  testWidgets('Continue with Google asks the Bloc', (tester) async {
    await pump(tester);

    await tapText(tester, 'Continue with Google');

    verify(() => bloc.add(const SignInProviderRequested(SocialProvider.google)))
        .called(1);
  });

  testWidgets('Sign in with Apple asks the Bloc', (tester) async {
    await pump(tester);

    await tapText(tester, 'Sign in with Apple');

    verify(() => bloc.add(const SignInProviderRequested(SocialProvider.apple)))
        .called(1);
  }, variant: ios);

  testWidgets('disables the buttons while a provider is signing in', (
    tester,
  ) async {
    when(() => bloc.state)
        .thenReturn(const SignInProviderInProgress(SocialProvider.google));
    await pump(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.tap(find.text('Continue with Google'), warnIfMissed: false);
    verifyNever(() => bloc.add(any()));
  });

  for (final (name, state, message) in <(String, SignInState, String)>[
    (
      'unavailable',
      const SignInProviderUnavailable(SocialProvider.google),
      "Google sign-in isn't available yet. Please use your email instead.",
    ),
    (
      'rejected',
      const SignInProviderFailure(
        SocialProvider.apple,
        AuthenticationFailure(),
      ),
      "We couldn't sign you in with Apple. Please try again.",
    ),
    (
      'offline',
      const SignInProviderFailure(SocialProvider.apple, NetworkFailure()),
      'No connection. Check your internet and try again.',
    ),
  ]) {
    testWidgets('shows a message when a provider is $name', (tester) async {
      whenListen(
        bloc,
        Stream.value(state),
        initialState: const SignInInitial(),
      );
      await pump(tester);
      await tester.pump();

      expect(find.text(message), findsOneWidget);
    });
  }

  for (final (label, link) in [
    ('Terms', AppLink.terms),
    ('Privacy Policy', AppLink.privacyPolicy),
  ]) {
    testWidgets('$label opens its page', (tester) async {
      await pump(tester);

      await tester.ensureVisible(find.textContaining('By continuing'));
      await tester.pumpAndSettle();
      // Tap near the middle of the link's last box: a link can wrap over two
      // lines in the narrow test window.
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byType(TermsNotice),
          matching: find.byType(RichText),
        ),
      );
      final start = paragraph.text.toPlainText().indexOf(label);
      final box = paragraph
          .getBoxesForSelection(
            TextSelection(
              baseOffset: start,
              extentOffset: start + label.length,
            ),
          )
          .last;
      // Offset from the exact middle, which can sit on a glyph boundary that
      // Flutter's text hit test skips.
      await tester.tapAt(
        paragraph.localToGlobal(box.toRect().center - const Offset(3, 0)),
      );

      verify(() => links.add(LinkOpened(link))).called(1);
    });
  }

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
