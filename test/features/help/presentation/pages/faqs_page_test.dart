import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/widgets/empty_view.dart';
import 'package:wheelwise/core/widgets/error_view.dart';
import 'package:wheelwise/core/widgets/loading_view.dart';
import 'package:wheelwise/features/help/domain/entities/faq.dart';
import 'package:wheelwise/features/help/presentation/bloc/faqs_bloc.dart';
import 'package:wheelwise/features/help/presentation/pages/faqs_page.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/help_mocks.dart';

void main() {
  late MockFaqsBloc bloc;

  const vehicle = Faq(
    id: '1',
    question: 'How do I add a vehicle?',
    answer: 'Open the Garage tab and tap Add vehicle.',
  );
  const fuel = Faq(
    id: '2',
    question: 'How is fuel average calculated?',
    answer: 'From two full-tank fill-ups.',
  );
  const faqs = [vehicle, fuel];
  const loaded = FaqsLoadSuccess(faqs: faqs, query: '', results: faqs);
  const supportPageText = 'support page';

  setUp(() => bloc = MockFaqsBloc());

  /// Pumps the page inside a router that also has the support route, so the
  /// page's links can be followed.
  Future<void> pumpPage(WidgetTester tester, {ThemeData? theme}) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => BlocProvider<FaqsBloc>.value(
            value: bloc,
            child: const FaqsPage(),
          ),
          routes: [
            GoRoute(
              path: 'support',
              name: AppRouteNames.support,
              builder: (_, _) => const Scaffold(body: Text(supportPageText)),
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
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows a loading indicator ($name)', (tester) async {
      when(() => bloc.state).thenReturn(const FaqsLoadInProgress());

      await pumpPage(tester, theme: theme);

      expect(find.byType(LoadingView), findsOneWidget);
      expect(find.text('FAQs'), findsOneWidget);
    });

    testWidgets('shows the questions and expands an answer ($name)', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(loaded);

      await pumpPage(tester, theme: theme);
      await tester.pumpAndSettle();

      expect(find.text(vehicle.question), findsOneWidget);
      expect(find.text(fuel.question), findsOneWidget);
      expect(find.text(vehicle.answer), findsNothing);
      expect(find.text('Still stuck?'), findsOneWidget);

      await tester.tap(find.text(vehicle.question));
      await tester.pumpAndSettle();

      expect(find.text(vehicle.answer), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the error with Retry ($name)', (tester) async {
      when(() => bloc.state)
          .thenReturn(const FaqsLoadFailure(NetworkFailure()));

      await pumpPage(tester, theme: theme);

      expect(find.byType(ErrorView), findsOneWidget);
      expect(
        find.text('No connection. Check your internet and try again.'),
        findsOneWidget,
      );
    });

    testWidgets('shows the no-results state ($name)', (tester) async {
      when(() => bloc.state).thenReturn(
        const FaqsLoadSuccess(faqs: faqs, query: 'insurance ', results: []),
      );

      await pumpPage(tester, theme: theme);

      expect(find.byType(EmptyView), findsOneWidget);
      expect(find.text('No questions match "insurance".'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });
  }

  testWidgets('Retry dispatches FaqsRequested', (tester) async {
    when(() => bloc.state).thenReturn(const FaqsLoadFailure(ServerFailure()));

    await pumpPage(tester);
    await tester.tap(find.text('Retry'));

    verify(() => bloc.add(const FaqsRequested())).called(1);
  });

  testWidgets('typing in the search box dispatches FaqsSearchChanged', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(loaded);

    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'fuel');

    verify(() => bloc.add(const FaqsSearchChanged('fuel'))).called(1);
  });

  testWidgets('shows a message when there are no FAQs at all', (tester) async {
    when(() => bloc.state)
        .thenReturn(const FaqsLoadSuccess(faqs: [], query: '', results: []));

    await pumpPage(tester);

    expect(find.text('No questions here yet.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('the no-results action opens Contact support', (tester) async {
    when(() => bloc.state)
        .thenReturn(const FaqsLoadSuccess(faqs: faqs, query: 'x', results: []));

    await pumpPage(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Contact support'));
    await tester.pumpAndSettle();

    expect(find.text(supportPageText), findsOneWidget);
  });

  testWidgets('the Still stuck card opens Contact support', (tester) async {
    when(() => bloc.state).thenReturn(loaded);

    await pumpPage(tester);
    await tester.tap(find.text('Still stuck?'));
    await tester.pumpAndSettle();

    expect(find.text(supportPageText), findsOneWidget);
  });

  testWidgets('pull-to-refresh dispatches FaqsRefreshed', (tester) async {
    when(() => bloc.state).thenReturn(loaded);

    await pumpPage(tester);
    await tester.fling(find.text(vehicle.question), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(() => bloc.add(const FaqsRefreshed())).called(1);
  });

  testWidgets('a failed refresh keeps the list and shows a snackbar', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(
        const FaqsRefreshFailure(
          faqs: faqs,
          query: '',
          results: faqs,
          failure: ServerFailure(),
        ),
      ),
      initialState: loaded,
    );

    await pumpPage(tester);
    await tester.pump();

    expect(find.text(vehicle.question), findsOneWidget);
    expect(
      find.text('Something went wrong on our side. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('has no assistant entry point', (tester) async {
    when(() => bloc.state).thenReturn(loaded);

    await pumpPage(tester);

    expect(find.textContaining('assistant'), findsNothing);
  });
}
