import 'package:wheelwise/core/links/domain/entities/app_link.dart';
import 'package:wheelwise/core/links/presentation/bloc/link_bloc.dart';

import '../../../../helpers/mocks/link_mocks.dart';

import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/domain/entities/image_source_type.dart';
import 'package:wheelwise/core/media/domain/entities/picked_image.dart';
import 'package:wheelwise/core/widgets/submit_button.dart';
import 'package:wheelwise/features/help/domain/entities/support_topic.dart';
import 'package:wheelwise/features/help/presentation/bloc/support_form_bloc.dart';
import 'package:wheelwise/features/help/presentation/pages/support_form_page.dart';
import 'package:wheelwise/features/help/presentation/widgets/attachment_preview.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/help_mocks.dart';

void main() {
  late MockSupportFormBloc bloc;

  // A valid 1x1 PNG, so Image.memory decodes it.
  final image = PickedImage(
    bytes: base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
      '+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    ),
    fileName: 'shot.png',
    mimeType: 'image/png',
  );
  const previousPageText = 'previous page';

  setUpAll(() => registerFallbackValue(const SupportFormAttachmentRemoved()));

  late MockLinkBloc links;

  setUp(() {
    links = MockLinkBloc();
    when(() => links.state).thenReturn(const LinkIdle());
    bloc = MockSupportFormBloc();
    when(() => bloc.state).thenReturn(const SupportFormReady());
  });

  /// Pumps the page on top of a previous route, so `pop` can be checked.
  /// Pass `settle: false` when a spinner keeps animating.
  Future<void> pumpPage(
    WidgetTester tester, {
    ThemeData? theme,
    bool settle = true,
  }) async {
    final router = GoRouter(
      initialLocation: '/support',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text(previousPageText)),
          routes: [
            GoRoute(
              path: 'support',
              builder: (_, _) => BlocProvider<SupportFormBloc>.value(
                value: bloc,
                child: const SupportFormPage(),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider<LinkBloc>.value(
        value: links,
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
  }

  Future<void> chooseTopic(WidgetTester tester, String label) async {
    await tester.tap(find.byType(DropdownButtonFormField<SupportTopic>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> tapSend(WidgetTester tester) async {
    await tester.ensureVisible(find.byType(SubmitButton));
    await tester.tap(find.byType(SubmitButton));
    await tester.pump();
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows the form ($name)', (tester) async {
      await pumpPage(tester, theme: theme);

      expect(find.text('Contact support'), findsOneWidget);
      expect(find.text('Email us'), findsOneWidget);
      expect(find.text('Send a message'), findsOneWidget);
      expect(find.text('Topic'), findsOneWidget);
      expect(find.text('Message'), findsOneWidget);
      expect(find.text('Attach screenshot'), findsOneWidget);
      expect(find.text('Send message'), findsOneWidget);
      expect(find.textContaining('assistant'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the attached screenshot ($name)', (tester) async {
      when(() => bloc.state).thenReturn(SupportFormReady(attachment: image));

      await pumpPage(tester, theme: theme);

      expect(find.byType(AttachmentPreview), findsOneWidget);
      expect(find.text('Attach screenshot'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('offers every topic', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byType(DropdownButtonFormField<SupportTopic>));
    await tester.pumpAndSettle();

    for (final label in [
      'Trip tracking',
      'Fuel or expenses',
      'Account',
      'Something else',
    ]) {
      expect(find.text(label), findsWidgets);
    }
  });

  testWidgets('Email us opens an email to support', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Email us'));
    await tester.pump();

    verify(() => links.add(const LinkOpened(AppLink.supportEmail))).called(1);
  });

  testWidgets('an empty form shows inline errors and sends nothing', (
    tester,
  ) async {
    await pumpPage(tester);

    await tapSend(tester);

    expect(find.text('Choose a topic'), findsOneWidget);
    expect(find.text('Enter a message'), findsOneWidget);
    verifyNever(() => bloc.add(any(that: isA<SupportFormSubmitted>())));
  });

  testWidgets('a blank message is rejected', (tester) async {
    await pumpPage(tester);
    await chooseTopic(tester, 'Account');
    await tester.enterText(find.byType(TextFormField), '   ');

    await tapSend(tester);

    expect(find.text('Enter a message'), findsOneWidget);
    verifyNever(() => bloc.add(any(that: isA<SupportFormSubmitted>())));
  });

  testWidgets('a valid form dispatches SupportFormSubmitted', (tester) async {
    await pumpPage(tester);
    await chooseTopic(tester, 'Fuel or expenses');
    await tester.enterText(find.byType(TextFormField), 'Average looks wrong');

    await tapSend(tester);

    verify(
      () => bloc.add(
        const SupportFormSubmitted(
          topic: SupportTopic.fuelOrExpenses,
          message: 'Average looks wrong',
        ),
      ),
    ).called(1);
  });

  testWidgets('the message field is limited to 2000 characters', (
    tester,
  ) async {
    await pumpPage(tester);

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.maxLength, 2000);
  });

  testWidgets('Attach screenshot asks for a source and picks from it', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.text('Attach screenshot'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();

    verify(
      () =>
          bloc.add(const SupportFormAttachmentPicked(ImageSourceType.gallery)),
    ).called(1);
  });

  testWidgets('dismissing the source sheet picks nothing', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Attach screenshot'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    verifyNever(() => bloc.add(any(that: isA<SupportFormAttachmentPicked>())));
  });

  testWidgets('removing the screenshot dispatches the event', (tester) async {
    when(() => bloc.state).thenReturn(SupportFormReady(attachment: image));
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Remove screenshot'));

    verify(() => bloc.add(const SupportFormAttachmentRemoved())).called(1);
  });

  testWidgets('while sending, the button spins and is disabled', (
    tester,
  ) async {
    when(() => bloc.state)
        .thenReturn(SupportFormSubmitInProgress(attachment: image));
    // Tall enough that the whole form is built without scrolling.
    tester.view
      ..physicalSize = const Size(800, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpPage(tester, settle: false);

    final button = tester.widget<SubmitButton>(find.byType(SubmitButton));
    expect(button.isLoading, isTrue);
    expect(button.onPressed, isNull);
    final preview = tester.widget<AttachmentPreview>(
      find.byType(AttachmentPreview),
    );
    expect(preview.onRemove, isNull);
  });

  testWidgets('a failed send shows a snackbar and stays on the page', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(const SupportFormSubmitFailure(failure: NetworkFailure())),
      initialState: const SupportFormSubmitInProgress(),
    );
    await pumpPage(tester);

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    expect(find.byType(SupportFormPage), findsOneWidget);
  });

  testWidgets('a failed pick shows a snackbar', (tester) async {
    whenListen(
      bloc,
      Stream.value(
        const SupportFormAttachmentFailure(failure: PermissionFailure()),
      ),
      initialState: const SupportFormReady(),
    );
    await pumpPage(tester);

    expect(find.text("You don't have permission to do that."), findsOneWidget);
  });

  testWidgets('a successful send closes the page with a snackbar', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(const SupportFormSubmitSuccess()),
      initialState: const SupportFormSubmitInProgress(),
    );
    await pumpPage(tester);

    expect(find.byType(SupportFormPage), findsNothing);
    expect(find.text(previousPageText), findsOneWidget);
    expect(find.text('Thanks! Your message has been sent.'), findsOneWidget);
  });
}
