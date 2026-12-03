import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/features/notifications/presentation/bloc/notification_badge_bloc.dart';
import 'package:wheelwise/features/notifications/presentation/widgets/notification_menu_tile.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/notifications_mocks.dart';

void main() {
  late MockNotificationBadgeBloc bloc;

  setUp(() {
    bloc = MockNotificationBadgeBloc();
    when(() => bloc.isClosed).thenReturn(false);
  });

  Future<GoRouter> pumpTile(WidgetTester tester, {ThemeData? theme}) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: BlocProvider<NotificationBadgeBloc>.value(
              value: bloc,
              child: const NotificationMenuTile(),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          name: AppRouteNames.notifications,
          builder: (_, _) => const Scaffold(body: Text('inbox')),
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
    await tester.pumpAndSettle();
    return router;
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows the unread count ($name)', (tester) async {
      when(() => bloc.state).thenReturn(const NotificationBadgeLoadSuccess(3));

      await pumpTile(tester, theme: theme);

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });
  }

  testWidgets('has no badge when nothing is unread', (tester) async {
    when(() => bloc.state).thenReturn(const NotificationBadgeInitial());

    await pumpTile(tester);

    expect(find.byType(Badge), findsNothing);
  });

  testWidgets('opens the inbox and refreshes on return', (tester) async {
    when(() => bloc.state).thenReturn(const NotificationBadgeInitial());
    final router = await pumpTile(tester);

    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('inbox'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    verify(() => bloc.add(const NotificationBadgeRequested())).called(1);
  });
}
