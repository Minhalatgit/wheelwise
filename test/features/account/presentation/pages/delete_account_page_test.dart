import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/widgets/submit_button.dart';
import 'package:wheelwise/features/account/presentation/bloc/delete_account_bloc.dart';
import 'package:wheelwise/features/account/presentation/pages/delete_account_page.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/account_mocks.dart';

void main() {
  late MockDeleteAccountBloc bloc;
  const previousPageText = 'previous page';

  setUpAll(() => registerFallbackValue(const DeleteAccountSubmitted()));

  setUp(() {
    bloc = MockDeleteAccountBloc();
    when(() => bloc.state).thenReturn(const DeleteAccountInitial());
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    ThemeData? theme,
    bool settle = true,
  }) async {
    // Tall enough for the whole page, so the lazy list builds every button.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/delete',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text(previousPageText)),
          routes: [
            GoRoute(
              path: 'delete',
              builder: (_, _) => BlocProvider<DeleteAccountBloc>.value(
                value: bloc,
                child: const DeleteAccountPage(),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: theme ?? AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  Finder confirmField() => find.byType(TextFormField);

  Future<void> tapDelete(WidgetTester tester) async {
    await tester.ensureVisible(find.byType(SubmitButton));
    await tester.tap(find.byType(SubmitButton));
    await tester.pump();
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('lists what gets removed ($name)', (tester) async {
      await pumpPage(tester, theme: theme);

      for (final text in [
        'Delete account',
        'Delete your account?',
        'This permanently removes:',
        'Your profile, photo and vehicles',
        'All fuel and expense entries, with their receipt photos',
        'Trip history, oil change records and support messages',
        "This can't be undone.",
        'Type DELETE to confirm',
        'Delete account permanently',
        'Cancel',
      ]) {
        await tester.ensureVisible(find.text(text).first);
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows progress while deleting ($name)', (tester) async {
      when(() => bloc.state).thenReturn(const DeleteAccountSubmitInProgress());

      await pumpPage(tester, theme: theme, settle: false);

      expect(
        tester.widget<SubmitButton>(find.byType(SubmitButton)).isLoading,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('does nothing until DELETE is typed', (tester) async {
    await pumpPage(tester);

    await tapDelete(tester);
    await tester.pump();
    expect(find.text('Type DELETE exactly to continue'), findsOneWidget);

    await tester.enterText(confirmField(), 'delete');
    await tapDelete(tester);
    await tester.pump();
    expect(find.text('Type DELETE exactly to continue'), findsOneWidget);

    verifyNever(() => bloc.add(any()));
  });

  testWidgets('deletes once DELETE is typed', (tester) async {
    await pumpPage(tester);

    await tester.enterText(confirmField(), ' DELETE ');
    await tapDelete(tester);

    verify(() => bloc.add(const DeleteAccountSubmitted())).called(1);
  });

  testWidgets('Cancel goes back', (tester) async {
    await pumpPage(tester);

    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text(previousPageText), findsOneWidget);
  });

  testWidgets('Cancel and the field are disabled while deleting', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(const DeleteAccountSubmitInProgress());

    await pumpPage(tester, settle: false);

    final cancel = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Cancel'),
    );
    expect(cancel.onPressed, isNull);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, isFalse);
  });

  testWidgets('shows a snackbar when the account is deleted', (tester) async {
    whenListen(
      bloc,
      Stream.value(const DeleteAccountSubmitSuccess()),
      initialState: const DeleteAccountSubmitInProgress(),
    );

    await pumpPage(tester, settle: false);
    await tester.pump();

    expect(find.text('Your account has been deleted.'), findsOneWidget);
  });

  testWidgets('a failure shows a snackbar and stays', (tester) async {
    whenListen(
      bloc,
      Stream.value(const DeleteAccountSubmitFailure(NetworkFailure())),
      initialState: const DeleteAccountInitial(),
    );

    await pumpPage(tester);

    expect(find.textContaining('No connection'), findsOneWidget);
    expect(find.text('Delete account permanently'), findsOneWidget);
  });
}
