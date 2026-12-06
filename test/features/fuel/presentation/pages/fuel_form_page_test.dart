import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/utils/date_format.dart';
import 'package:wheelwise/features/fuel/domain/entities/fuel_entry_details.dart';
import 'package:wheelwise/features/fuel/presentation/bloc/fuel_form_bloc.dart';
import 'package:wheelwise/features/fuel/presentation/pages/fuel_form_page.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/fuel_mocks.dart';
import '../../../../helpers/pump_app.dart';
import '../../fuel_test_data.dart';
import '../../../../helpers/keyboard.dart';

void main() {
  late MockFuelFormBloc bloc;

  setUpAll(() => registerFallbackValue(const FuelFormDeleted()));

  setUp(() => bloc = MockFuelFormBloc());

  Widget page() => BlocProvider<FuelFormBloc>.value(
    value: bloc,
    child: const FuelFormPage(),
  );

  FuelFormReady creating() => FuelFormReady(vehicle: testVehicle);
  FuelFormReady editing() =>
      FuelFormReady(vehicle: testVehicle, entry: fuelEntry());

  Future<void> pumpState(
    WidgetTester tester,
    FuelFormState state, {
    ThemeData? theme,
  }) async {
    when(() => bloc.state).thenReturn(state);
    await tester.pumpApp(page(), theme: theme);
  }

  Future<void> enter(WidgetTester tester, String field, String text) =>
      tester.enterText(find.byKey(Key('fuelForm.$field')), text);

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows an empty add form ($name)', (tester) async {
      await pumpState(tester, creating(), theme: theme);

      expect(find.text('Add fuel'), findsOneWidget);
      expect(find.text('Vehicle now: 48,300 km'), findsOneWidget);
      expect(find.text('Rs 0'), findsOneWidget);
      expect(find.byTooltip('Delete'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fills the edit form ($name)', (tester) async {
      await pumpState(tester, editing(), theme: theme);

      expect(find.text('Edit fuel'), findsOneWidget);
      expect(find.text('48,300'), findsOneWidget);
      expect(find.text('32'), findsOneWidget);
      expect(find.text('285'), findsOneWidget);
      expect(find.text('Shell Clifton'), findsOneWidget);
      expect(find.text('Rs 9,120'), findsOneWidget);
      expect(find.byTooltip('Delete'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('updates the total while typing', (tester) async {
    await pumpState(tester, creating());

    await enter(tester, 'litres', '10');
    await enter(tester, 'price', '285.5');
    await tester.pump();

    expect(find.text('Rs 2,855'), findsOneWidget);
  });

  testWidgets('validates the required fields', (tester) async {
    await pumpState(tester, creating());

    await save(tester);

    expect(find.textContaining('Enter a reading'), findsOneWidget);
    expect(find.textContaining('Enter litres above 0'), findsOneWidget);
    expect(find.textContaining('Enter a price above 0'), findsOneWidget);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('submits the typed values, dated today', (tester) async {
    await pumpState(tester, creating());

    await enter(tester, 'odometer', '48400');
    await enter(tester, 'litres', '30.5');
    await enter(tester, 'price', '283');
    await tester.ensureVisible(find.text('Full tank'));
    await tester.tap(find.text('Full tank'));
    await save(tester);

    verify(
      () => bloc.add(
        FuelFormSubmitted(
          FuelEntryDetails(
            date: DateOnly.of(DateTime.now()),
            odometerKm: 48400,
            litres: 30.5,
            pricePerLitre: 283,
            isFullTank: false,
            station: '',
          ),
        ),
      ),
    ).called(1);
  });

  testWidgets('picks another date', (tester) async {
    await pumpState(tester, editing());

    await tester.tap(find.byKey(const Key('fuelForm.date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await save(tester);

    verify(
      () =>
          bloc.add(FuelFormSubmitted(fuelDetails(date: DateTime(2026, 12, 2)))),
    ).called(1);
  });

  testWidgets('deletes only after confirming', (tester) async {
    await pumpState(tester, editing());

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    verifyNever(() => bloc.add(const FuelFormDeleted()));

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    verify(() => bloc.add(const FuelFormDeleted())).called(1);
  });

  testWidgets('shows a spinner while saving', (tester) async {
    whenListen(
      bloc,
      Stream<FuelFormState>.value(
        FuelFormSubmitInProgress(vehicle: testVehicle),
      ),
      initialState: creating(),
    );

    await tester.pumpApp(page());
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('a failed save shows a snackbar and keeps the values', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream<FuelFormState>.value(
        FuelFormSubmitFailure(
          vehicle: testVehicle,
          entry: fuelEntry(),
          failure: const ValidationFailure(
            ValidationReason.odometerBelowPrevious,
            limit: 48000,
          ),
        ),
      ),
      initialState: editing(),
    );

    await tester.pumpApp(page());
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('48,000 km'), findsOneWidget);
    expect(find.text('Shell Clifton'), findsOneWidget);
  });

  testWidgets('Retry loads the entry again', (tester) async {
    await pumpState(
      tester,
      const FuelFormLoadFailure(entryId: 'f1', failure: NetworkFailure()),
    );

    await tester.tap(find.text('Retry'));

    verify(() => bloc.add(const FuelFormStarted(entryId: 'f1'))).called(1);
  });

  testWidgets('asks for a first vehicle', (tester) async {
    await pumpState(tester, const FuelFormNoVehicle());

    expect(find.textContaining('Add your first vehicle'), findsOneWidget);
    expect(find.text('Add vehicle'), findsOneWidget);
  });

  for (final (state, message) in [
    (FuelFormSubmitSuccess(vehicle: testVehicle), 'Fuel entry added'),
    (
      FuelFormSubmitSuccess(vehicle: testVehicle, entry: fuelEntry()),
      'Changes saved',
    ),
    (
      FuelFormDeleteSuccess(vehicle: testVehicle, entry: fuelEntry()),
      'Fuel entry deleted',
    ),
  ]) {
    testWidgets('"$message" closes the form with true', (tester) async {
      whenListen(
        bloc,
        Stream<FuelFormState>.fromFuture(
          Future.delayed(const Duration(seconds: 1), () => state),
        ),
        initialState: creating(),
      );
      bool? popped;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () async =>
                    popped = await context.push<bool>('/form'),
                child: const Text('open'),
              ),
            ),
          ),
          GoRoute(path: '/form', builder: (_, _) => page()),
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

      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(popped, isTrue);
      expect(find.text(message), findsOneWidget);
    });
  }

  testWidgets('keyboard "Next" walks the fields, "Done" closes it', (
    tester,
  ) async {
    await pumpState(tester, creating());
    Finder input(String name) => find.byKey(Key('fuelForm.$name'));

    for (final (from, to) in [
      ('odometer', 'litres'),
      ('litres', 'price'),
      ('price', 'station'),
    ]) {
      await pressKeyboardAction(tester, input(from), TextInputAction.next);
      expect(hasFocus(tester, input(to)), isTrue, reason: '$from -> $to');
    }
    await pressKeyboardAction(tester, input('station'), TextInputAction.done);

    expect(tester.testTextInput.isVisible, isFalse);
  });
}
