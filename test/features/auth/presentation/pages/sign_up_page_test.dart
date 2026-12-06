import 'package:flutter/rendering.dart';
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

  const agreement = 'I agree to the Terms and Privacy Policy';

  Finder agreementText() => find.byWidgetPredicate(
    (w) => w is RichText && w.text.toPlainText() == agreement,
  );

  /// Taps a bold link a little left of its middle: the exact middle can sit
  /// on a glyph boundary that Flutter's text hit test skips.
  Future<void> tapLink(WidgetTester tester, String label) async {
    await tester.ensureVisible(agreementText());
    await tester.pumpAndSettle();
    final paragraph = tester.renderObject<RenderParagraph>(agreementText());
    final start = paragraph.text.toPlainText().indexOf(label);
    final box = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + label.length),
        )
        .last;
    await tester.tapAt(
      paragraph.localToGlobal(box.toRect().center - const Offset(3, 0)),
    );
    await tester.pumpAndSettle();
  }

  /// Taps the plain "I agree to the" part of the sentence.
  Future<void> tapPlainText(WidgetTester tester) async {
    await tester.ensureVisible(agreementText());
    await tester.pumpAndSettle();
    final paragraph = tester.renderObject<RenderParagraph>(agreementText());
    final box = paragraph
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 'I agree'.length),
        )
        .first;
    await tester.tapAt(paragraph.localToGlobal(box.toRect().center));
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
      expect(agreementText(), findsOneWidget);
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
    await tapPlainText(tester);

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

    await tapLink(tester, 'Terms');
    verify(() => links.add(const LinkOpened(AppLink.terms))).called(1);
    verifyNever(() => links.add(const LinkOpened(AppLink.privacyPolicy)));

    await tapLink(tester, 'Privacy Policy');
    verify(() => links.add(const LinkOpened(AppLink.privacyPolicy))).called(1);
    verifyNever(() => links.add(const LinkOpened(AppLink.terms)));
    // Opening a link leaves the box alone.
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
  });

  testWidgets('the agreement has bold links and plain text around them', (
    tester,
  ) async {
    await pump(tester);

    final bold = <String>[];
    tester.widget<RichText>(agreementText()).text.visitChildren((span) {
      if (span is TextSpan && span.style?.fontWeight == FontWeight.w700) {
        bold.add(span.text!);
      }
      return true;
    });
    expect(bold, ['Terms', 'Privacy Policy']);
  });

  testWidgets('tapping the plain text toggles the box', (tester) async {
    await pump(tester);

    await tapPlainText(tester);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tapPlainText(tester);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
  });

  testWidgets('the checkbox is labelled with the whole sentence', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    final row = tester.getSemantics(
      find.ancestor(of: agreementText(), matching: find.byType(InkWell)).first,
    );
    // The merged label joins the text pieces and links with line breaks.
    final label = row.getSemanticsData().label.replaceAll(RegExp(r'\s+'), ' ');
    expect(label, agreement);
    handle.dispose();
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
    testWidgets('shows the unchecked error without overflow ($name)', (
      tester,
    ) async {
      await pump(tester, theme: theme);

      await tapCreate(tester);

      expect(
        find.text('Please agree to the Terms and Privacy Policy to continue'),
        findsOneWidget,
      );
      final row = find
          .ancestor(of: agreementText(), matching: find.byType(InkWell))
          .first;
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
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
