import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/features/home/presentation/bloc/home_bloc.dart';
import 'package:wheelwise/features/home/presentation/pages/home_page.dart';
import 'package:wheelwise/features/notifications/presentation/bloc/notification_badge_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_recording_bloc.dart';

import '../../../../helpers/mocks/home_mocks.dart';
import '../../../../helpers/mocks/notifications_mocks.dart';
import '../../../../helpers/mocks/trips_mocks.dart';
import '../../../trips/trip_test_data.dart';
import '../../../../helpers/pump_app.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../home_test_data.dart';

void main() {
  late MockHomeBloc bloc;
  late MockNotificationBadgeBloc badge;
  late MockTripRecordingBloc recording;

  final loaded = HomeLoadSuccess(
    firstName: 'Ali',
    vehicle: corolla,
    dashboard: sampleDashboard,
  );

  setUp(() {
    bloc = MockHomeBloc();
    badge = MockNotificationBadgeBloc();
    recording = MockTripRecordingBloc();
    when(() => recording.state).thenReturn(const TripIdle());
    when(() => badge.state).thenReturn(const NotificationBadgeLoadSuccess(2));
  });

  Future<void> pump(
    WidgetTester tester,
    HomeState state, {
    ThemeData? theme,
    int hour = 18,
  }) async {
    tester.view
      ..physicalSize = const Size(400, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => bloc.state).thenReturn(state);
    await tester.pumpApp(
      MultiBlocProvider(
        providers: [
          BlocProvider<HomeBloc>.value(value: bloc),
          BlocProvider<NotificationBadgeBloc>.value(value: badge),
          BlocProvider<TripRecordingBloc>.value(value: recording),
        ],
        child: HomePage(clock: () => DateTime(2026, 12, 3, hour)),
      ),
      theme: theme,
    );
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows the live trip card ($name)', (tester) async {
      when(() => recording.state).thenReturn(TripInProgress(activeTrip()));

      await pump(tester, loaded, theme: theme);

      expect(find.text('Trip recording'), findsOneWidget);
      expect(find.text('12.4 km · 24 min · Toyota Corolla'), findsOneWidget);
    });

    testWidgets('shows the dashboard ($name)', (tester) async {
      await pump(tester, loaded, theme: theme);

      for (final text in [
        'Good evening',
        'Ali',
        'Toyota Corolla 2020',
        'ABC-123',
        '48,250 km',
        '12.4 km/L',
        '250 km left',
        'Rs 38,450',
        '1,140 km',
        'PSO Clifton',
        'Car wash',
        'Yesterday',
      ]) {
        expect(find.textContaining(text), findsWidgets, reason: text);
      }
      expect(find.byTooltip('Notifications, 2 unread'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('greets by time of day', (tester) async {
    await pump(tester, loaded, hour: 8);
    expect(find.text('Good morning'), findsOneWidget);

    await pump(tester, loaded, hour: 13);
    expect(find.text('Good afternoon'), findsOneWidget);
  });

  testWidgets('shows placeholders without data', (tester) async {
    await pump(
      tester,
      HomeLoadSuccess(vehicle: corolla, dashboard: emptyDashboard),
    );

    expect(find.text('—'), findsNWidgets(2));
    expect(find.text('Oil change due'), findsNothing);
    expect(
      find.text('Fuel and expenses you add will show up here.'),
      findsOneWidget,
    );
  });

  testWidgets('asks for a vehicle when there is none', (tester) async {
    await pump(tester, const HomeNoVehicle());

    expect(find.text('Add vehicle'), findsOneWidget);
    expect(find.text('Add expense'), findsNothing);
  });

  testWidgets('Retry reloads after a failed load', (tester) async {
    await pump(tester, const HomeLoadFailure(NetworkFailure()));

    await tester.tap(find.text('Retry'));

    verify(() => bloc.add(const HomeRequested())).called(1);
  });

  testWidgets('shows a snackbar when a refresh fails', (tester) async {
    whenListen(
      bloc,
      Stream<HomeState>.value(
        HomeRefreshFailure(
          vehicle: corolla,
          dashboard: sampleDashboard,
          failure: const NetworkFailure(),
        ),
      ),
      initialState: loaded,
    );
    await pump(tester, loaded);
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('reloads when its tab becomes visible again', (tester) async {
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    when(() => bloc.state).thenReturn(const HomeNoVehicle());
    await tester.pumpApp(
      MultiBlocProvider(
        providers: [
          BlocProvider<HomeBloc>.value(value: bloc),
          BlocProvider<NotificationBadgeBloc>.value(value: badge),
          BlocProvider<TripRecordingBloc>.value(value: recording),
        ],
        child: ValueListenableBuilder(
          valueListenable: visible,
          builder: (_, enabled, child) =>
              TickerMode(enabled: enabled, child: child!),
          child: const HomePage(),
        ),
      ),
    );
    verifyNever(() => bloc.add(const HomeRefreshed()));

    visible.value = false;
    await tester.pump();
    visible.value = true;
    await tester.pump();

    verify(() => bloc.add(const HomeRefreshed())).called(1);
    verify(() => badge.add(const NotificationBadgeRequested())).called(1);
  });
}
