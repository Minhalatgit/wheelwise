import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/di/injection.dart';
import 'package:wheelwise/features/auth/domain/entities/auth_user.dart';
import 'package:wheelwise/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wheelwise/features/fuel/presentation/bloc/fuel_form_bloc.dart';
import 'package:wheelwise/features/fuel/presentation/bloc/fuel_log_bloc.dart';
import 'package:wheelwise/features/fuel/presentation/pages/fuel_form_page.dart';
import 'package:wheelwise/features/fuel/presentation/pages/fuel_log_page.dart';
import 'package:wheelwise/features/home/presentation/bloc/home_bloc.dart';
import 'package:wheelwise/features/home/presentation/pages/home_page.dart';
import 'package:wheelwise/features/notifications/presentation/bloc/notification_badge_bloc.dart';
import 'package:wheelwise/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:wheelwise/features/notifications/presentation/pages/notifications_page.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_change_bloc.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_change_log_bloc.dart';
import 'package:wheelwise/features/oil_change/presentation/pages/oil_change_log_page.dart';
import 'package:wheelwise/features/oil_change/presentation/pages/oil_change_page.dart';
import 'package:wheelwise/features/profile/domain/entities/profile.dart';
import 'package:wheelwise/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:wheelwise/features/profile/presentation/pages/profile_page.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';
import 'package:wheelwise/features/theme/presentation/bloc/theme_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_detail_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_history_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_recording_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_settings_bloc.dart';
import 'package:wheelwise/features/trips/presentation/pages/live_trip_page.dart';
import 'package:wheelwise/features/trips/presentation/pages/trip_detail_page.dart';
import 'package:wheelwise/features/trips/presentation/pages/trip_history_page.dart';
import 'package:wheelwise/features/trips/presentation/pages/trip_settings_page.dart';
import 'package:wheelwise/features/vehicles/presentation/bloc/vehicles_bloc.dart';
import 'package:wheelwise/features/vehicles/presentation/pages/vehicles_page.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../helpers/mocks.dart';
import '../../helpers/mocks/auth_mocks.dart';
import '../../features/home/home_test_data.dart';
import '../../features/vehicles/vehicle_test_data.dart';
import '../../helpers/mocks/fuel_mocks.dart';
import '../../helpers/mocks/home_mocks.dart';
import '../../helpers/mocks/notifications_mocks.dart';
import '../../helpers/mocks/oil_change_mocks.dart';
import '../../helpers/mocks/profile_mocks.dart';
import '../../helpers/mocks/trips_mocks.dart';
import '../../helpers/mocks/vehicles_mocks.dart';

void main() {
  late MockThemeBloc themeBloc;
  late MockAuthBloc authBloc;
  late MockProfileBloc profileBloc;
  late GoRouter router;
  late MockTripRecordingBloc recordingBloc;
  final detailBlocs = <MockTripDetailBloc>[];

  const user = AuthUser(id: 'u1', email: 'ali@example.com');

  setUp(() {
    themeBloc = MockThemeBloc();
    when(() => themeBloc.state)
        .thenReturn(const ThemeLoadSuccess(AppThemeMode.system));
    authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(const AuthAuthenticated(user));
    profileBloc = MockProfileBloc();
    when(() => profileBloc.state).thenReturn(
      const ProfileLoadSuccess(
        Profile(id: 'u1', email: 'ali@example.com', fullName: 'Ali'),
      ),
    );
    // The Profile tab's route builder resolves its Bloc from get_it.
    getIt.registerFactory<ProfileBloc>(() => profileBloc);
    getIt.registerFactory<NotificationBadgeBloc>(() {
      final bloc = MockNotificationBadgeBloc();
      when(() => bloc.state).thenReturn(const NotificationBadgeInitial());
      return bloc;
    });
    getIt.registerFactory<HomeBloc>(() {
      final bloc = MockHomeBloc();
      when(() => bloc.state).thenReturn(
        HomeLoadSuccess(vehicle: corolla, dashboard: emptyDashboard),
      );
      return bloc;
    });
    router = AppRouter.create(authBloc: authBloc);
    recordingBloc = MockTripRecordingBloc();
    when(() => recordingBloc.state).thenReturn(const TripIdle());
    detailBlocs.clear();
    getIt
      ..registerFactory<TripHistoryBloc>(() {
        final bloc = MockTripHistoryBloc();
        when(() => bloc.state).thenReturn(const TripHistoryNoVehicle());
        return bloc;
      })
      ..registerFactory<TripSettingsBloc>(() {
        final bloc = MockTripSettingsBloc();
        when(() => bloc.state).thenReturn(const TripSettingsLoadInProgress());
        return bloc;
      })
      ..registerFactory<TripDetailBloc>(() {
        final bloc = MockTripDetailBloc();
        when(() => bloc.state).thenReturn(const TripDetailLoadInProgress());
        detailBlocs.add(bloc);
        return bloc;
      });
    // The Garage tab's route builder resolves its Bloc from get_it.
    getIt.registerFactory<VehiclesBloc>(() {
      final bloc = MockVehiclesBloc();
      when(() => bloc.state).thenReturn(const VehiclesLoadSuccess([]));
      return bloc;
    });
  });

  tearDown(() async {
    router.dispose();
    await getIt.reset();
  });

  Future<void> pumpRouter(WidgetTester tester, {ThemeData? theme}) {
    return tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeBloc>.value(value: themeBloc),
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<TripRecordingBloc>.value(value: recordingBloc),
        ],
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('starts on Home with four tabs ($name)', (tester) async {
      await pumpRouter(tester, theme: theme);
      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('switches to the Garage and Profile tabs', (tester) async {
    await pumpRouter(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Garage'));
    await tester.pumpAndSettle();
    expect(find.byType(VehiclesPage), findsOneWidget);
    expect(router.state.matchedLocation, AppRoutes.garage);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, AppRoutes.profile);
    expect(find.byType(ProfilePage), findsOneWidget);
    verify(() => profileBloc.add(const ProfileRequested())).called(1);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('opens Oil change from Home, and the log form', (tester) async {
    getIt
      ..registerFactory<OilChangeBloc>(() {
        final bloc = MockOilChangeBloc();
        when(() => bloc.state).thenReturn(const OilChangeNoVehicle());
        return bloc;
      })
      ..registerFactory<OilChangeLogBloc>(() {
        final bloc = MockOilChangeLogBloc();
        when(() => bloc.state).thenReturn(const OilChangeLogNoVehicle());
        return bloc;
      });
    await pumpRouter(tester);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Oil change'));
    await tester.tap(find.text('Oil change'));
    await tester.pumpAndSettle();
    expect(find.byType(OilChangePage), findsOneWidget);

    router.pushNamed(AppRouteNames.oilChangeLog);
    await tester.pumpAndSettle();
    expect(find.byType(OilChangeLogPage), findsOneWidget);
  });

  testWidgets('opens the fuel log from Home, and the fuel forms', (
    tester,
  ) async {
    final formEvents = <MockFuelFormBloc>[];
    getIt
      ..registerFactory<FuelLogBloc>(() {
        final bloc = MockFuelLogBloc();
        when(() => bloc.state).thenReturn(FuelLogNoVehicle(DateTime(2026, 12)));
        return bloc;
      })
      ..registerFactory<FuelFormBloc>(() {
        final bloc = MockFuelFormBloc();
        when(() => bloc.state).thenReturn(const FuelFormNoVehicle());
        formEvents.add(bloc);
        return bloc;
      });
    await pumpRouter(tester);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Fuel log'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fuel log'));
    await tester.pumpAndSettle();
    expect(find.byType(FuelLogPage), findsOneWidget);

    router.push(AppRoutes.fuelNew);
    await tester.pumpAndSettle();
    expect(find.byType(FuelFormPage), findsOneWidget);
    verify(() => formEvents.last.add(const FuelFormStarted())).called(1);

    router.push('/fuel/f1/edit');
    await tester.pumpAndSettle();
    verify(() => formEvents.last.add(const FuelFormStarted(entryId: 'f1')))
        .called(1);
  });

  testWidgets('opens the notifications inbox', (tester) async {
    final bloc = MockNotificationsBloc();
    when(() => bloc.state).thenReturn(const NotificationsLoadSuccess([]));
    getIt.registerFactory<NotificationsBloc>(() => bloc);
    await pumpRouter(tester);
    await tester.pumpAndSettle();

    router.push(AppRoutes.notifications);
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsPage), findsOneWidget);
    verify(() => bloc.add(const NotificationsRequested())).called(1);
  });

  testWidgets('opens the Trips tab and the trip screens', (tester) async {
    await pumpRouter(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.route_outlined).last);
    await tester.pumpAndSettle();
    expect(find.byType(TripHistoryPage), findsOneWidget);

    router.push(AppRoutes.liveTrip);
    await tester.pumpAndSettle();
    expect(find.byType(LiveTripPage), findsOneWidget);

    router.push(AppRoutes.tripSettings);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(TripSettingsPage), findsOneWidget);
    expect(detailBlocs, isEmpty);

    router.push('/trips/t1');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(TripDetailPage), findsOneWidget);
    verify(() => detailBlocs.single.add(const TripDetailRequested('t1')))
        .called(1);
  });

  test('route paths with an id use the shared parameter name', () {
    for (final path in [
      AppRoutes.vehicleEdit,
      AppRoutes.fuelEdit,
      AppRoutes.expenseEdit,
      AppRoutes.tripDetail,
    ]) {
      expect(path, contains(':${AppRouteParams.id}'));
    }
  });
}
