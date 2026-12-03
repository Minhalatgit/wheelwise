import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

/// Stand-ins for the pages the expense screens open.
const addPageText = 'add expense page';
const editPageText = 'edit expense page';
const vehiclePageText = 'add vehicle page';

final themes = [('light', AppTheme.light), ('dark', AppTheme.dark)];

/// Pumps [page] on top of a start route, so it can pop. Stand-in routes pop
/// with `true` when tapped.
Future<GoRouter> pumpExpensePage(
  WidgetTester tester,
  Widget page, {
  ThemeData? theme,
}) async {
  Widget standIn(String text) => Builder(
    builder: (context) => Scaffold(
      body: TextButton(onPressed: () => context.pop(true), child: Text(text)),
    ),
  );
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const Scaffold()),
      GoRoute(path: '/page', builder: (_, _) => page),
      GoRoute(
        path: AppRoutes.expenseNew,
        name: AppRouteNames.expenseNew,
        builder: (_, _) => standIn(addPageText),
      ),
      GoRoute(
        path: AppRoutes.expenseEdit,
        name: AppRouteNames.expenseEdit,
        builder: (_, state) =>
            standIn('$editPageText ${state.pathParameters['id']}'),
      ),
      GoRoute(
        path: AppRoutes.vehicleNew,
        name: AppRouteNames.vehicleNew,
        builder: (_, _) => standIn(vehiclePageText),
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
  // Not pumpAndSettle: a loading spinner never settles.
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  return router;
}
