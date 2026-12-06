import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/features/fuel/presentation/bloc/fuel_log_bloc.dart';
import 'package:wheelwise/features/fuel/presentation/pages/fuel_log_page.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/fuel_mocks.dart';
import '../../../../helpers/pump_app.dart';
import '../../fuel_test_data.dart';

void main() {
  late MockFuelLogBloc bloc;

  setUp(() => bloc = MockFuelLogBloc());

  Widget page() => BlocProvider<FuelLogBloc>.value(
    value: bloc,
    child: FuelLogPage(currentMonth: today),
  );

  FuelLogLoadSuccess loaded() => FuelLogLoadSuccess(
    vehicle: testVehicle,
    vehicles: [testVehicle],
    summary: fuelSummary(
      entries: [
        fuelEntry(),
        fuelEntry(id: 'f2', station: null, isFullTank: false),
      ],
    ),
  );

  Future<void> pumpState(
    WidgetTester tester,
    FuelLogState state, {
    ThemeData? theme,
  }) async {
    when(() => bloc.state).thenReturn(state);
    await tester.pumpApp(page(), theme: theme);
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows the month, stats and entries ($name)', (tester) async {
      await pumpState(tester, loaded(), theme: theme);

      expect(find.text('Dec 2026'), findsOneWidget);
      expect(find.text('Honda City'), findsOneWidget);
      expect(find.text('32.0 L'), findsWidgets);
      expect(find.text('Rs 9,120'), findsWidgets);
      expect(find.text('12.4 km/L'), findsOneWidget);
      expect(find.text('Shell Clifton'), findsOneWidget);
      expect(find.text('Dec 3, 2026 · 48,300 km'), findsWidgets);
      expect(find.text('Rs 285/L'), findsWidgets);
      expect(find.text('Partial fill'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the empty month ($name)', (tester) async {
      await pumpState(
        tester,
        FuelLogLoadSuccess(
          vehicle: testVehicle,
          vehicles: [testVehicle],
          summary: fuelSummary(entries: []),
        ),
        theme: theme,
      );

      expect(find.text('No fuel entries this month.'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows a dash without an average', (tester) async {
    await pumpState(
      tester,
      FuelLogLoadSuccess(
        vehicle: testVehicle,
        vehicles: [testVehicle],
        summary: fuelSummary(average: null),
      ),
    );

    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('shows a spinner while loading', (tester) async {
    await pumpState(tester, FuelLogLoadInProgress(december));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Retry asks again after a failed load', (tester) async {
    await pumpState(
      tester,
      FuelLogLoadFailure(december, const NetworkFailure()),
    );

    await tester.tap(find.text('Retry'));

    verify(() => bloc.add(const FuelLogRequested())).called(1);
  });

  testWidgets('asks for a first vehicle without a month switcher', (
    tester,
  ) async {
    await pumpState(tester, FuelLogNoVehicle(december));

    expect(find.textContaining('Add your first vehicle'), findsOneWidget);
    expect(find.text('Dec 2026'), findsNothing);
  });

  testWidgets('the arrow asks for the previous month', (tester) async {
    await pumpState(tester, loaded());

    await tester.tap(find.byIcon(Icons.chevron_left_rounded));

    verify(() => bloc.add(FuelLogMonthChanged(DateTime(2026, 11)))).called(1);
  });

  testWidgets('shows a snackbar when a refresh fails', (tester) async {
    whenListen(
      bloc,
      Stream<FuelLogState>.value(
        FuelLogRefreshFailure(
          vehicle: testVehicle,
          vehicles: [testVehicle],
          summary: fuelSummary(),
          failure: const NetworkFailure(),
        ),
      ),
      initialState: loaded(),
    );

    await tester.pumpApp(page());
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Shell Clifton'), findsOneWidget);
  });

  testWidgets('pull-to-refresh asks for a refresh', (tester) async {
    await pumpState(tester, loaded());

    await tester.fling(find.text('Honda City'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(() => bloc.add(const FuelLogRefreshed())).called(1);
  });

  group('opening the form', () {
    Future<GoRouter> pumpRouter(WidgetTester tester) async {
      when(() => bloc.state).thenReturn(loaded());
      Widget form(BuildContext context, GoRouterState state) => Scaffold(
        body: TextButton(
          onPressed: () => context.pop(true),
          child: Text('form ${state.uri}'),
        ),
      );
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => page()),
          GoRoute(
            path: AppRoutes.fuelNew,
            name: AppRouteNames.fuelNew,
            builder: form,
          ),
          GoRoute(
            path: AppRoutes.fuelEdit,
            name: AppRouteNames.fuelEdit,
            builder: form,
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      return router;
    }

    for (final (target, location) in [
      ('Add fuel', '/fuel/new?vehicle=v1'),
      ('Shell Clifton', '/fuel/f1/edit'),
    ]) {
      testWidgets('$location, then refreshes after a save', (tester) async {
        await pumpRouter(tester);

        await tester.tap(find.text(target));
        await tester.pumpAndSettle();
        await tester.tap(find.text('form $location'));
        await tester.pumpAndSettle();

        verify(() => bloc.add(const FuelLogRefreshed())).called(1);
      });
    }
  });
}
