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
import 'package:wheelwise/features/vehicles/presentation/bloc/vehicles_bloc.dart';
import 'package:wheelwise/features/vehicles/presentation/pages/vehicles_page.dart';
import 'package:wheelwise/features/vehicles/presentation/widgets/vehicle_card.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';

void main() {
  late MockVehiclesBloc bloc;

  final vehicles = [corolla, honda];
  final loaded = VehiclesLoadSuccess(vehicles);
  const addPageText = 'add vehicle page';
  const editPageText = 'edit vehicle page';

  setUpAll(() => registerFallbackValue(const VehiclesRequested()));

  setUp(() => bloc = MockVehiclesBloc());

  /// Pumps the page in a router that also has the add / edit routes.
  Future<void> pumpPage(WidgetTester tester, {ThemeData? theme}) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => BlocProvider<VehiclesBloc>.value(
            value: bloc,
            child: const VehiclesPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.vehicleNew,
          name: AppRouteNames.vehicleNew,
          builder: (_, _) => const Scaffold(body: Text(addPageText)),
        ),
        GoRoute(
          path: AppRoutes.vehicleEdit,
          name: AppRouteNames.vehicleEdit,
          builder: (_, state) => Scaffold(
            body: Text(
              '$editPageText ${state.pathParameters[AppRouteParams.id]}',
            ),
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
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows a loading indicator ($name)', (tester) async {
      when(() => bloc.state).thenReturn(const VehiclesLoadInProgress());

      await pumpPage(tester, theme: theme);

      expect(find.byType(LoadingView), findsOneWidget);
      expect(find.text('My vehicles'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('shows each vehicle with its details ($name)', (tester) async {
      when(() => bloc.state).thenReturn(loaded);

      await pumpPage(tester, theme: theme);
      await tester.pumpAndSettle();

      expect(find.byType(VehicleCard), findsNWidgets(2));
      expect(find.text('Toyota Corolla'), findsOneWidget);
      expect(find.text('2020 · ABC-123'), findsOneWidget);
      expect(find.text('48,250 km'), findsOneWidget);
      expect(find.text('Honda CG 125'), findsOneWidget);
      expect(find.text('2023 · KHI-4567'), findsOneWidget);
      expect(find.text('5,400 km'), findsOneWidget);
      expect(find.text('Petrol'), findsNWidgets(2));
      expect(find.text('Car'), findsOneWidget);
      expect(find.text('Bike'), findsOneWidget);
      // Only the default vehicle has the badge.
      expect(find.text('Default'), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(VehicleCard, 'Toyota Corolla'),
          matching: find.text('Default'),
        ),
        findsOneWidget,
      );
      expect(find.text('Edit'), findsNWidgets(2));
      expect(find.text('Delete'), findsNWidgets(2));
      expect(
        find.text('Tap a vehicle to make it your default vehicle.'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FloatingActionButton, 'Add vehicle'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the error with Retry ($name)', (tester) async {
      when(() => bloc.state)
          .thenReturn(const VehiclesLoadFailure(NetworkFailure()));

      await pumpPage(tester, theme: theme);

      expect(find.byType(ErrorView), findsOneWidget);
      expect(
        find.text('No connection. Check your internet and try again.'),
        findsOneWidget,
      );
    });

    testWidgets('shows the empty state ($name)', (tester) async {
      when(() => bloc.state).thenReturn(const VehiclesLoadSuccess([]));

      await pumpPage(tester, theme: theme);

      expect(find.byType(EmptyView), findsOneWidget);
      expect(
        find.text(
          'Add your first vehicle to start tracking fuel, expenses and oil '
          'changes.',
        ),
        findsOneWidget,
      );
      expect(find.byType(FloatingActionButton), findsNothing);
    });
  }

  testWidgets('Retry dispatches VehiclesRequested', (tester) async {
    when(() => bloc.state)
        .thenReturn(const VehiclesLoadFailure(ServerFailure()));

    await pumpPage(tester);
    await tester.tap(find.text('Retry'));

    verify(() => bloc.add(const VehiclesRequested())).called(1);
  });

  testWidgets('the empty state action opens Add vehicle', (tester) async {
    when(() => bloc.state).thenReturn(const VehiclesLoadSuccess([]));

    await pumpPage(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Add vehicle'));
    await tester.pumpAndSettle();

    expect(find.text(addPageText), findsOneWidget);
  });

  testWidgets('the Add vehicle button opens Add vehicle', (tester) async {
    when(() => bloc.state).thenReturn(loaded);

    await pumpPage(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text(addPageText), findsOneWidget);
  });

  testWidgets('tapping a card makes it the default vehicle', (tester) async {
    when(() => bloc.state).thenReturn(loaded);

    await pumpPage(tester);
    await tester.tap(find.text('Honda CG 125'));

    verify(() => bloc.add(DefaultVehicleSelected(honda))).called(1);
  });

  testWidgets('Edit opens the vehicle in the form', (tester) async {
    when(() => bloc.state).thenReturn(loaded);

    await pumpPage(tester);
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(VehicleCard, 'Honda CG 125'),
        matching: find.text('Edit'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('$editPageText v2'), findsOneWidget);
  });

  testWidgets('Delete asks first, then dispatches VehicleDeleted', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(loaded);

    await pumpPage(tester);
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(VehicleCard, 'Honda CG 125'),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Delete Honda CG 125?'), findsOneWidget);
    expect(
      find.text(
        "Its fuel entries, expenses, oil changes and trips will be deleted "
        "too. This can't be undone.",
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();

    verify(() => bloc.add(VehicleDeleted(honda))).called(1);
  });

  testWidgets('cancelling the delete dialog does nothing', (tester) async {
    when(() => bloc.state).thenReturn(loaded);

    await pumpPage(tester);
    await tester.tap(find.text('Delete').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    verifyNever(() => bloc.add(any()));
  });

  testWidgets('pull-to-refresh dispatches VehiclesRefreshed', (tester) async {
    when(() => bloc.state).thenReturn(loaded);

    await pumpPage(tester);
    await tester.fling(find.text('Toyota Corolla'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(() => bloc.add(const VehiclesRefreshed())).called(1);
  });

  testWidgets('a failed action keeps the list and shows a snackbar', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(
        VehiclesActionFailure(
          vehicles: vehicles,
          failure: const ServerFailure(),
        ),
      ),
      initialState: loaded,
    );

    await pumpPage(tester);
    await tester.pump();

    expect(find.text('Toyota Corolla'), findsOneWidget);
    expect(
      find.text('Something went wrong on our side. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('changing the default vehicle shows a snackbar', (tester) async {
    whenListen(
      bloc,
      Stream.value(
        DefaultVehicleChangeSuccess(vehicles: vehicles, vehicle: honda),
      ),
      initialState: loaded,
    );

    await pumpPage(tester);
    await tester.pump();

    expect(
      find.text('Honda CG 125 is now your default vehicle.'),
      findsOneWidget,
    );
  });

  testWidgets('deleting a vehicle shows a snackbar', (tester) async {
    whenListen(
      bloc,
      Stream.value(VehicleDeleteSuccess(vehicles: vehicles)),
      initialState: loaded,
    );

    await pumpPage(tester);
    await tester.pump();

    expect(find.text('Vehicle deleted'), findsOneWidget);
  });
}
