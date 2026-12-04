import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/widgets/error_view.dart';
import 'package:wheelwise/core/widgets/loading_view.dart';
import 'package:wheelwise/core/widgets/submit_button.dart';
import 'package:wheelwise/features/vehicles/domain/entities/fuel_type.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_details.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_type.dart';
import 'package:wheelwise/features/vehicles/presentation/bloc/vehicle_form_bloc.dart';
import 'package:wheelwise/features/vehicles/presentation/pages/vehicle_form_page.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';
import '../../../../helpers/keyboard.dart';

void main() {
  late MockVehicleFormBloc bloc;

  const previousPageText = 'previous page';

  setUpAll(() => registerFallbackValue(const VehicleFormDeleted()));

  setUp(() {
    bloc = MockVehicleFormBloc();
    when(() => bloc.state).thenReturn(const VehicleFormReady());
  });

  /// Pumps the page on top of a previous route, so `pop` can be checked.
  /// The view is tall enough to show the whole form.
  Future<void> pumpPage(
    WidgetTester tester, {
    ThemeData? theme,
    bool settle = true,
  }) async {
    tester.view
      ..physicalSize = const Size(800, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/form',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text(previousPageText)),
          routes: [
            GoRoute(
              path: 'form',
              builder: (_, _) => BlocProvider<VehicleFormBloc>.value(
                value: bloc,
                child: const VehicleFormPage(),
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

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  String fieldText(WidgetTester tester, String label) =>
      tester.widget<TextFormField>(field(label)).controller!.text;

  Future<void> fillValidForm(WidgetTester tester) async {
    await tester.tap(find.text('Bike'));
    await tester.enterText(field('Make'), 'Honda');
    await tester.enterText(field('Model'), 'CG 125');
    await tester.enterText(field('Year'), '2023');
    await tester.enterText(field('Registration no.'), 'KHI-4567');
    await tester.enterText(field('Current odometer'), '5400');
    await tester.pump();
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows an empty form when adding ($name)', (tester) async {
      await pumpPage(tester, theme: theme);

      expect(find.text('Add vehicle'), findsOneWidget);
      expect(find.byTooltip('Delete'), findsNothing);
      for (final label in [
        'Make',
        'Model',
        'Year',
        'Registration no.',
        'Current odometer',
        'Oil change interval',
      ]) {
        expect(field(label), findsOneWidget, reason: label);
      }
      expect(find.text('Car'), findsOneWidget);
      expect(find.text('Bike'), findsOneWidget);
      for (final fuel in ['Petrol', 'Diesel', 'CNG', 'Hybrid']) {
        expect(find.widgetWithText(ChoiceChip, fuel), findsOneWidget);
      }
      expect(fieldText(tester, 'Oil change interval'), '3000');
      expect(find.text('Use as default vehicle'), findsOneWidget);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('fills the form when editing ($name)', (tester) async {
      when(() => bloc.state).thenReturn(VehicleFormReady(vehicle: honda));

      await pumpPage(tester, theme: theme);

      expect(find.text('Edit vehicle'), findsOneWidget);
      expect(find.byTooltip('Delete'), findsOneWidget);
      expect(fieldText(tester, 'Make'), 'Honda');
      expect(fieldText(tester, 'Model'), 'CG 125');
      expect(fieldText(tester, 'Year'), '2023');
      expect(fieldText(tester, 'Registration no.'), 'KHI-4567');
      expect(fieldText(tester, 'Current odometer'), '5400');
      expect(fieldText(tester, 'Oil change interval'), '1000');
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a loading indicator while loading ($name)', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(const VehicleFormLoadInProgress());

      await pumpPage(tester, theme: theme, settle: false);

      expect(find.byType(LoadingView), findsOneWidget);
      expect(find.text('Edit vehicle'), findsOneWidget);
    });

    testWidgets('shows the load error with Retry ($name)', (tester) async {
      when(() => bloc.state).thenReturn(
        const VehicleFormLoadFailure(
          vehicleId: 'v2',
          failure: NotFoundFailure(),
        ),
      );

      await pumpPage(tester, theme: theme);

      expect(find.byType(ErrorView), findsOneWidget);
      expect(
        find.text("We couldn't find what you were looking for."),
        findsOneWidget,
      );
    });
  }

  testWidgets('Retry loads the vehicle again', (tester) async {
    when(() => bloc.state).thenReturn(
      const VehicleFormLoadFailure(vehicleId: 'v2', failure: ServerFailure()),
    );

    await pumpPage(tester);
    await tester.tap(find.text('Retry'));

    verify(() => bloc.add(const VehicleFormStarted(vehicleId: 'v2'))).called(1);
  });

  testWidgets('Save with an empty form shows inline errors', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.text('Enter the make'), findsOneWidget);
    expect(find.text('Enter the model'), findsOneWidget);
    expect(find.textContaining('Enter a year from 1950 to '), findsOneWidget);
    expect(find.text('Enter the registration number'), findsOneWidget);
    expect(find.text('Enter a reading from 0 to 9,999,999 km'), findsOneWidget);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('rejects a year after next year', (tester) async {
    final nextYear = DateTime.now().year + 1;
    await pumpPage(tester);
    await tester.enterText(field('Year'), '${nextYear + 1}');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.text('Enter a year from 1950 to $nextYear'), findsOneWidget);
  });

  testWidgets('rejects an oil interval outside 100 to 50,000 km', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.enterText(field('Oil change interval'), '50');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(
      find.text('Enter an interval from 100 to 50,000 km'),
      findsOneWidget,
    );
  });

  testWidgets('the oil interval follows the type until the user edits it', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.text('Bike'));
    await tester.pump();
    expect(fieldText(tester, 'Oil change interval'), '1000');

    await tester.tap(find.text('Car'));
    await tester.pump();
    expect(fieldText(tester, 'Oil change interval'), '3000');

    await tester.enterText(field('Oil change interval'), '5000');
    await tester.tap(find.text('Bike'));
    await tester.pump();
    expect(fieldText(tester, 'Oil change interval'), '5000');
  });

  testWidgets('a saved custom oil interval is kept when the type changes', (
    tester,
  ) async {
    when(
      () => bloc.state,
    ).thenReturn(VehicleFormReady(vehicle: corolla.copyWithOilInterval(5000)));

    await pumpPage(tester);
    await tester.tap(find.text('Bike'));
    await tester.pump();

    expect(fieldText(tester, 'Oil change interval'), '5000');
  });

  testWidgets('Save sends every value', (tester) async {
    await pumpPage(tester);
    await fillValidForm(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'CNG'));
    await tester.tap(find.text('Use as default vehicle'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pump();

    verify(
      () => bloc.add(
        const VehicleFormSubmitted(
          VehicleDetails(
            type: VehicleType.bike,
            make: 'Honda',
            model: 'CG 125',
            year: 2023,
            registrationNo: 'KHI-4567',
            fuelType: FuelType.cng,
            odometerKm: 5400,
            oilIntervalKm: 1000,
            makeDefault: true,
          ),
        ),
      ),
    ).called(1);
  });

  testWidgets('number fields accept digits only', (tester) async {
    await pumpPage(tester);
    await tester.enterText(field('Current odometer'), '12,3a4');

    expect(fieldText(tester, 'Current odometer'), '1234');
  });

  testWidgets('the default vehicle cannot be switched off', (tester) async {
    when(() => bloc.state).thenReturn(VehicleFormReady(vehicle: corolla));

    await pumpPage(tester);

    final tile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(tile.value, isTrue);
    expect(tile.onChanged, isNull);
    expect(
      find.text(
        'This is your default vehicle. To change it, tap another vehicle in '
        'your garage.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows a spinner while saving', (tester) async {
    when(() => bloc.state).thenReturn(const VehicleFormSubmitInProgress());

    await pumpPage(tester, settle: false);

    final button = tester.widget<SubmitButton>(find.byType(SubmitButton));
    expect(button.isLoading, isTrue);
  });

  testWidgets('a new vehicle shows a snackbar and closes the page', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(const VehicleFormSubmitSuccess()),
      initialState: const VehicleFormReady(),
    );

    await pumpPage(tester);

    expect(find.text(previousPageText), findsOneWidget);
    expect(find.text('Vehicle added'), findsOneWidget);
  });

  testWidgets('saved changes show a snackbar and close the page', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(VehicleFormSubmitSuccess(vehicle: honda)),
      initialState: VehicleFormReady(vehicle: honda),
    );

    await pumpPage(tester);

    expect(find.text(previousPageText), findsOneWidget);
    expect(find.text('Changes saved'), findsOneWidget);
  });

  testWidgets('a failed save shows a snackbar and keeps the values', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(
        VehicleFormSubmitFailure(
          vehicle: honda,
          failure: const NetworkFailure(),
        ),
      ),
      initialState: VehicleFormReady(vehicle: honda),
    );

    await pumpPage(tester);

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    expect(fieldText(tester, 'Make'), 'Honda');
    expect(find.text(previousPageText), findsNothing);
  });

  testWidgets('Delete asks first, then dispatches VehicleFormDeleted', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(VehicleFormReady(vehicle: honda));

    await pumpPage(tester);
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete Honda CG 125?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();

    verify(() => bloc.add(const VehicleFormDeleted())).called(1);
  });

  testWidgets('cancelling the delete dialog does nothing', (tester) async {
    when(() => bloc.state).thenReturn(VehicleFormReady(vehicle: honda));

    await pumpPage(tester);
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    verifyNever(() => bloc.add(any()));
  });

  testWidgets('a deleted vehicle shows a snackbar and closes the page', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(VehicleFormDeleteSuccess(vehicle: honda)),
      initialState: VehicleFormReady(vehicle: honda),
    );

    await pumpPage(tester);

    expect(find.text(previousPageText), findsOneWidget);
    expect(find.text('Vehicle deleted'), findsOneWidget);
  });

  testWidgets('keyboard "Next" walks the fields, "Done" closes it', (
    tester,
  ) async {
    await pumpPage(tester);

    for (final (from, to) in [
      ('Make', 'Model'),
      ('Model', 'Year'),
      ('Year', 'Registration no.'),
      ('Registration no.', 'Current odometer'),
      ('Current odometer', 'Oil change interval'),
    ]) {
      await pressKeyboardAction(tester, field(from), TextInputAction.next);
      expect(hasFocus(tester, field(to)), isTrue, reason: '$from -> $to');
    }
    await pressKeyboardAction(
      tester,
      field('Oil change interval'),
      TextInputAction.done,
    );

    expect(tester.testTextInput.isVisible, isFalse);
  });
}
