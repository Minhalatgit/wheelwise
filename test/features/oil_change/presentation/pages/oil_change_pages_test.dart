import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/widgets/error_view.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_change_bloc.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_change_log_bloc.dart';
import 'package:wheelwise/features/oil_change/presentation/pages/oil_change_log_page.dart';
import 'package:wheelwise/features/oil_change/presentation/pages/oil_change_page.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/oil_change_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../oil_change_test_data.dart';
import '../../../../helpers/keyboard.dart';

final themes = [('light', AppTheme.light), ('dark', AppTheme.dark)];

/// Pumps [page] on top of a start route, so it can pop.
Future<void> pumpPage(
  WidgetTester tester,
  Widget page, {
  ThemeData? theme,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const Scaffold()),
      GoRoute(path: '/page', builder: (_, _) => page),
      GoRoute(
        path: AppRoutes.oilChangeLog,
        name: AppRouteNames.oilChangeLog,
        builder: (context, _) => TextButton(
          onPressed: () => context.pop(true),
          child: const Text('log page'),
        ),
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
  router.push('/page');
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() {
    registerFallbackValue(const OilChangeRefreshed());
    registerFallbackValue(const OilChangeLogStarted());
  });

  group('OilChangePage', () {
    late MockOilChangeBloc bloc;

    setUp(() => bloc = MockOilChangeBloc());

    Widget page() => BlocProvider<OilChangeBloc>.value(
      value: bloc,
      child: const OilChangePage(),
    );

    void show(OilChangeState state) => when(() => bloc.state).thenReturn(state);

    for (final (name, theme) in themes) {
      testWidgets('shows status and history ($name)', (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        show(OilChangeLoadSuccess(corolla, [corolla], overview));

        await pumpPage(tester, page(), theme: theme);

        expect(find.text('750 km left'), findsOneWidget);
        expect(find.text('49,000 km'), findsOneWidget);
        expect(find.text('Notify at 300 km left'), findsOneWidget);
        expect(find.text('46,000 km · Shell Helix 5W-30'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('explains an empty history', (tester) async {
      show(OilChangeLoadSuccess(corolla, [corolla], emptyOverview));
      await pumpPage(tester, page());

      expect(find.text('No oil changes logged yet.'), findsOneWidget);
      expect(find.text('Log an oil change'), findsOneWidget);
    });

    testWidgets('retries a failed load', (tester) async {
      show(const OilChangeLoadFailure(NetworkFailure()));
      await pumpPage(tester, page());

      expect(find.byType(ErrorView), findsOneWidget);
      await tester.tap(find.text('Retry'));
      verify(() => bloc.add(const OilChangeRequested())).called(1);
    });

    testWidgets('toggles a reminder and deletes after confirming', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      show(OilChangeLoadSuccess(corolla, [corolla], overview));
      await pumpPage(tester, page());

      await tester.tap(find.byKey(const Key('oilChange.timeReminder')));
      verify(() => bloc.add(const OilChangeTimeReminderToggled(true)))
          .called(1);

      await tester.tap(find.byTooltip('Delete').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      verify(() => bloc.add(const OilChangeDeleted('o2'))).called(1);
    });

    testWidgets('refreshes after logging', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      show(OilChangeLoadSuccess(corolla, [corolla], overview));
      await pumpPage(tester, page());

      await tester.tap(find.text('Log an oil change'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('log page'));
      await tester.pumpAndSettle();

      verify(() => bloc.add(const OilChangeRefreshed())).called(1);
    });

    testWidgets('shows a snackbar when permission is refused', (tester) async {
      whenListen(
        bloc,
        Stream.value(OilChangePermissionDenied(corolla, [corolla], overview)),
        initialState: OilChangeLoadSuccess(corolla, [corolla], overview),
      );
      await pumpPage(tester, page());

      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('OilChangeLogPage', () {
    late MockOilChangeLogBloc bloc;

    setUp(() => bloc = MockOilChangeLogBloc());

    Widget page() => BlocProvider<OilChangeLogBloc>.value(
      value: bloc,
      child: const OilChangeLogPage(),
    );

    for (final (name, theme) in themes) {
      testWidgets('validates, then submits ($name)', (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        when(() => bloc.state).thenReturn(OilChangeLogReady(corolla));
        await pumpPage(tester, page(), theme: theme);

        await tester.tap(find.text('Save'));
        await tester.pump();
        expect(find.text('Enter the cost, or 0'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('oilChangeForm.cost')),
          '7800',
        );
        await tester.tap(find.text('Save'));

        final event =
            verify(() => bloc.add(captureAny())).captured.single
                as OilChangeLogSubmitted;
        expect(event.odometerKm, 48250);
        expect(event.cost, 7800);
      });
    }

    testWidgets('keyboard "Next" walks the fields, "Done" closes it', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(OilChangeLogReady(corolla));
      await pumpPage(tester, page());
      Finder input(String name) => find.byKey(Key('oilChangeForm.$name'));

      for (final (from, to) in [
        ('odometer', 'description'),
        ('description', 'cost'),
      ]) {
        await pressKeyboardAction(tester, input(from), TextInputAction.next);
        expect(hasFocus(tester, input(to)), isTrue, reason: '$from -> $to');
      }
      await pressKeyboardAction(tester, input('cost'), TextInputAction.done);

      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('shows a snackbar when saving fails', (tester) async {
      whenListen(
        bloc,
        Stream<OilChangeLogState>.value(
          OilChangeLogSubmitFailure(corolla, [corolla], const NetworkFailure()),
        ),
        initialState: OilChangeLogReady(corolla),
      );
      await pumpPage(tester, page());

      expect(find.byType(SnackBar), findsOneWidget);
    });
  });
}
