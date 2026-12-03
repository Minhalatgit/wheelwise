import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/features/trips/domain/entities/active_trip.dart';
import 'package:wheelwise/features/trips/domain/entities/location_access.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_detail_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_history_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_recording_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_settings_bloc.dart';
import 'package:wheelwise/features/trips/presentation/pages/live_trip_page.dart';
import 'package:wheelwise/features/trips/presentation/pages/trip_detail_page.dart';
import 'package:wheelwise/features/trips/presentation/pages/trip_history_page.dart';
import 'package:wheelwise/features/trips/presentation/pages/trip_settings_page.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/trips_mocks.dart';
import '../../../../helpers/pump_app.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../trip_test_data.dart';

void main() {
  late MockTripRecordingBloc recording;
  late MockTripHistoryBloc history;
  late MockTripDetailBloc detail;
  late MockTripSettingsBloc settings;

  setUp(() {
    recording = MockTripRecordingBloc();
    history = MockTripHistoryBloc();
    detail = MockTripDetailBloc();
    settings = MockTripSettingsBloc();
    when(() => recording.state).thenReturn(const TripIdle());
  });

  Future<void> pump(
    WidgetTester tester,
    Widget page, {
    ThemeData? theme,
    Size size = const Size(400, 1400),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpApp(
      MultiBlocProvider(
        providers: [
          BlocProvider<TripRecordingBloc>.value(value: recording),
          BlocProvider<TripHistoryBloc>.value(value: history),
          BlocProvider<TripDetailBloc>.value(value: detail),
          BlocProvider<TripSettingsBloc>.value(value: settings),
        ],
        child: page,
      ),
      theme: theme,
    );
  }

  const live = LiveTripPage(isMapAvailable: false);
  const detailPage = TripDetailPage(isMapAvailable: false);
  final historyPage = TripHistoryPage(clock: () => DateTime(2026, 12, 3, 20));

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('live trip without a map key ($name)', (tester) async {
      when(() => recording.state).thenReturn(TripInProgress(activeTrip()));

      await pump(tester, live, theme: theme);

      for (final text in [
        "The map isn't available yet. Your route is still being recorded.",
        'Recording · Toyota Corolla',
        '12.4 km',
        '24 min',
        '31 km/h',
        'End trip',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('Resume recording'), findsNothing);
    });

    testWidgets('history ($name)', (tester) async {
      when(() => history.state)
          .thenReturn(TripHistoryLoadSuccess(corolla, sampleHistory));

      await pump(tester, historyPage, theme: theme);

      for (final text in [
        '18 trips',
        '214.0 km',
        '7h 40m',
        'Start trip',
        'Today',
        'Clifton → DHA Phase 6',
        '12.4 km · 24 min',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('detail ($name)', (tester) async {
      when(() => detail.state)
          .thenReturn(TripDetailLoadSuccess(sampleTrip, corolla));

      await pump(tester, detailPage, theme: theme);

      expect(find.text("The map isn't available yet."), findsOneWidget);
      expect(find.text('Clifton → DHA Phase 6'), findsOneWidget);
      expect(find.text('Toyota Corolla'), findsOneWidget);
      expect(find.text('Delete trip'), findsOneWidget);
    });

    testWidgets('settings ($name)', (tester) async {
      when(
        () => settings.state,
      ).thenReturn(TripSettingsLoadSuccess([corolla], LocationAccess.denied));

      await pump(tester, const TripSettingsPage(), theme: theme);

      expect(find.text('Toyota Corolla'), findsOneWidget);
      expect(find.text('Not allowed'), findsOneWidget);
      await tester.tap(find.text('Allow location'));
      verify(() => settings.add(const TripSettingsLocationActionRequested()))
          .called(1);
      expect(find.text('Turn off battery optimisation'), findsOneWidget);
    });
  }

  testWidgets('live trip fits a small screen', (tester) async {
    when(() => recording.state).thenReturn(
      TripInProgress(activeTrip(status: ActiveTripStatus.interrupted)),
    );

    await pump(tester, live, size: const Size(320, 568));

    expect(tester.takeException(), isNull);
  });

  testWidgets('live trip buttons dispatch events', (tester) async {
    when(() => recording.state).thenReturn(
      TripInProgress(activeTrip(status: ActiveTripStatus.interrupted)),
    );
    await pump(tester, live);

    await tester.tap(find.text('End trip'));
    await tester.tap(find.text('Resume recording'));
    await tester.tap(find.text('Discard trip'));
    await tester.pumpAndSettle();
    verifyNever(() => recording.add(const TripDiscardRequested()));
    await tester.tap(find.widgetWithText(TextButton, 'Discard trip').last);
    await tester.pumpAndSettle();

    verify(() => recording.add(const TripEndRequested())).called(1);
    verify(() => recording.add(const TripResumeRequested())).called(1);
    verify(() => recording.add(const TripDiscardRequested())).called(1);
  });

  testWidgets('permission steps', (tester) async {
    when(() => recording.state).thenReturn(const TripPermissionExplanation());
    await pump(tester, live);
    await tester.tap(find.text('Continue'));
    verify(() => recording.add(const TripPermissionRequested())).called(1);

    when(() => recording.state)
        .thenReturn(const TripPermissionBlocked(LocationAccess.deniedForever));
    await pump(
      tester,
      const LiveTripPage(isMapAvailable: false, key: Key('b')),
    );
    await tester.tap(find.text('Open settings'));
    verify(() => recording.add(const TripPermissionSettingsOpened())).called(1);
  });

  testWidgets('a failed save shows a snackbar', (tester) async {
    final trip = activeTrip();
    whenListen(
      recording,
      Stream.value(TripInProgress(trip, failure: const NetworkFailure())),
      initialState: TripInProgress(trip),
    );

    await pump(tester, live);
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('starting from history starts and opens the live screen', (
    tester,
  ) async {
    when(() => history.state)
        .thenReturn(TripHistoryLoadSuccess(corolla, emptyHistory));
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => historyPage),
        GoRoute(
          path: '/live',
          name: AppRouteNames.liveTrip,
          builder: (_, _) => const Text('live screen'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<TripRecordingBloc>.value(value: recording),
          BlocProvider<TripHistoryBloc>.value(value: history),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );

    expect(find.textContaining('No trips yet'), findsOneWidget);
    await tester.tap(find.text('Start trip'));
    await tester.pumpAndSettle();

    verify(() => recording.add(const TripStartRequested())).called(1);
    expect(find.text('live screen'), findsOneWidget);
  });

  testWidgets('history load failure offers Retry', (tester) async {
    when(() => history.state)
        .thenReturn(const TripHistoryLoadFailure(NetworkFailure()));
    await pump(tester, historyPage);

    await tester.tap(find.text('Retry'));

    verify(() => history.add(const TripHistoryRequested())).called(1);
  });

  testWidgets('history without a vehicle', (tester) async {
    when(() => history.state).thenReturn(const TripHistoryNoVehicle());

    await pump(tester, historyPage);

    expect(
      find.text('Add your first vehicle to record trips.'),
      findsOneWidget,
    );
  });

  testWidgets('delete asks first', (tester) async {
    when(() => detail.state)
        .thenReturn(TripDetailLoadSuccess(sampleTrip, null));
    await pump(tester, detailPage);

    await tester.tap(find.text('Delete trip'));
    await tester.pumpAndSettle();
    verifyNever(() => detail.add(const TripDetailDeleted()));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    verify(() => detail.add(const TripDetailDeleted())).called(1);
  });

  testWidgets('no battery tip on iOS', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    when(() => settings.state)
        .thenReturn(TripSettingsLoadSuccess([corolla], LocationAccess.granted));

    await pump(tester, const TripSettingsPage());

    expect(find.text('Allowed'), findsOneWidget);
    expect(find.text('Turn off battery optimisation'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });
}
