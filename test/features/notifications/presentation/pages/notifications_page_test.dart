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
import 'package:wheelwise/features/notifications/domain/entities/app_notification.dart';
import 'package:wheelwise/features/notifications/domain/entities/notification_details.dart';
import 'package:wheelwise/features/notifications/domain/entities/notification_type.dart';
import 'package:wheelwise/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:wheelwise/features/notifications/presentation/pages/notifications_page.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/notifications_mocks.dart';

void main() {
  late MockNotificationsBloc bloc;

  final now = DateTime(2026, 12, 3, 12);

  AppNotification notification(
    String id,
    NotificationType type, {
    NotificationDetails? details,
    Duration age = const Duration(hours: 2),
    bool read = false,
  }) => AppNotification(
    id: id,
    type: type,
    details: details,
    createdAt: now.subtract(age),
    readAt: read ? now : null,
  );

  final oil = notification(
    'n1',
    NotificationType.oilChangeDue,
    details: const OilChangeDueDetails(vehicleName: 'Honda City', kmLeft: 680),
  );
  final welcome = notification(
    'n2',
    NotificationType.welcome,
    age: const Duration(days: 3),
    read: true,
  );

  setUp(() => bloc = MockNotificationsBloc());

  void stub(NotificationsState state) =>
      when(() => bloc.state).thenReturn(state);

  Future<GoRouter> pumpPage(
    WidgetTester tester, {
    ThemeData? theme,
    bool withOilRoute = true,
    bool settle = true,
  }) async {
    GoRoute stubRoute(String path, String name) => GoRoute(
      path: path,
      name: name,
      builder: (_, _) => Scaffold(body: Text('$name page')),
    );
    final router = GoRouter(
      initialLocation: AppRoutes.notifications,
      routes: [
        GoRoute(
          path: AppRoutes.notifications,
          builder: (_, _) => BlocProvider<NotificationsBloc>.value(
            value: bloc,
            child: NotificationsPage(clock: () => now),
          ),
        ),
        if (withOilRoute)
          stubRoute(AppRoutes.oilChange, AppRouteNames.oilChange),
        stubRoute(AppRoutes.fuelLog, AppRouteNames.fuelLog),
        stubRoute(AppRoutes.expenses, AppRouteNames.expenses),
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
    return router;
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('groups into Today and Earlier ($name)', (tester) async {
      stub(NotificationsLoadSuccess([oil, welcome]));

      await pumpPage(tester, theme: theme);

      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('EARLIER'), findsOneWidget);
      expect(
        find.text('Honda City is 680 km away from its next oil change.'),
        findsOneWidget,
      );
      expect(find.text('2 hours ago'), findsOneWidget);
      expect(find.text('Nov 30, 2026'), findsOneWidget);
      expect(find.byType(Badge), findsOneWidget);
      expect(find.text('Mark all read'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('renders every type, with and without details', (tester) async {
    tester.view.physicalSize = const Size(1200, 6000);
    addTearDown(tester.view.reset);
    final all = <AppNotification>[
      for (final type in NotificationType.values)
        notification('generic-$type', type),
      notification(
        'due',
        NotificationType.oilChangeDue,
        details: const OilChangeDueDetails(vehicleName: 'City', kmLeft: -20),
      ),
      notification(
        'fuel',
        NotificationType.fuelAverageImproved,
        details: const FuelAverageImprovedDetails(
          vehicleName: 'City',
          kmPerLitre: 14,
          previousKmPerLitre: 12.5,
        ),
      ),
      notification(
        'route',
        NotificationType.tripSaved,
        details: const TripSavedDetails(
          distanceKm: 14.2,
          startLabel: 'Clifton',
          endLabel: 'DHA',
        ),
      ),
      notification(
        'trip',
        NotificationType.tripSaved,
        details: const TripSavedDetails(distanceKm: 3),
      ),
      notification(
        'summary',
        NotificationType.monthlySummary,
        details: MonthlySummaryDetails(
          month: DateTime(2026, 11),
          totalSpent: 41200,
        ),
      ),
    ];
    stub(NotificationsLoadSuccess(all));

    await pumpPage(tester);

    for (final text in [
      'An oil change is coming up.',
      'Your fuel average has improved.',
      'Your trip was saved.',
      'Your monthly summary is ready.',
      'Update the app to see the details.',
      'City is due for an oil change.',
      'City is doing 14.0 km/L this month, up from 12.5 km/L.',
      'Clifton → DHA · 14.2 km',
      'A 3.0 km trip was saved.',
      'Nov 2026: you spent Rs 41,200 across fuel and expenses.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  for (final (type, page) in [
    (NotificationType.oilChangeDue, 'oilChange page'),
    (NotificationType.fuelAverageImproved, 'fuelLog page'),
    (NotificationType.monthlySummary, 'expenses page'),
  ]) {
    testWidgets('tapping $type marks it read and opens $page', (tester) async {
      stub(NotificationsLoadSuccess([notification('n1', type)]));
      await pumpPage(tester);

      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();

      verify(() => bloc.add(const NotificationOpened('n1'))).called(1);
      expect(find.text(page), findsOneWidget);
    });
  }

  testWidgets('stays put while the oil change route is missing', (
    tester,
  ) async {
    stub(NotificationsLoadSuccess([oil]));
    await pumpPage(tester, withOilRoute: false);

    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();

    verify(() => bloc.add(const NotificationOpened('n1'))).called(1);
    expect(find.byType(NotificationsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mark all read', (tester) async {
    stub(NotificationsLoadSuccess([oil]));
    await pumpPage(tester);

    await tester.tap(find.text('Mark all read'));

    verify(() => bloc.add(const NotificationsAllMarkedRead())).called(1);
  });

  testWidgets('hides Mark all read when everything is read', (tester) async {
    stub(NotificationsLoadSuccess([welcome]));
    await pumpPage(tester);

    expect(find.text('Mark all read'), findsNothing);
  });

  testWidgets('pull to refresh, also when empty', (tester) async {
    stub(const NotificationsLoadSuccess([]));
    await pumpPage(tester);
    expect(find.byType(EmptyView), findsOneWidget);

    await tester.fling(find.byType(EmptyView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(() => bloc.add(const NotificationsRefreshed())).called(1);
  });

  testWidgets('shows loading', (tester) async {
    stub(const NotificationsLoadInProgress());
    await pumpPage(tester, settle: false);

    expect(find.byType(LoadingView), findsOneWidget);
  });

  testWidgets('Retry after a load failure', (tester) async {
    stub(const NotificationsLoadFailure(NetworkFailure()));
    await pumpPage(tester);
    expect(find.byType(ErrorView), findsOneWidget);

    await tester.tap(find.text('Retry'));

    verify(() => bloc.add(const NotificationsRequested())).called(1);
  });

  testWidgets('shows a snackbar when an action fails', (tester) async {
    whenListen(
      bloc,
      Stream<NotificationsState>.value(
        NotificationsActionFailure([oil], const NetworkFailure()),
      ),
      initialState: NotificationsLoadSuccess([oil]),
    );

    await pumpPage(tester);

    expect(find.byType(SnackBar), findsOneWidget);
  });
}
