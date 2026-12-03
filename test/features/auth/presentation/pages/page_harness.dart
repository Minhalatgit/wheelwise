import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

/// Both themes, for tests of how pages look.
final themes = [('light', AppTheme.light), ('dark', AppTheme.dark)];

/// Text shown by the stand-in for the route named [name], with its query.
String routeStub(String name, [Map<String, String> query = const {}]) =>
    'route:$name$query';

/// Pumps [page] (with [bloc] provided) as the first route of a real
/// [GoRouter], so `pushNamed` / `goNamed` work. The other auth routes show
/// [routeStub] text instead of their pages.
Future<GoRouter> pumpAuthPage<B extends StateStreamableSource<Object?>>(
  WidgetTester tester, {
  required B bloc,
  required Widget page,
  ThemeData? theme,
}) async {
  Widget stub(String name, GoRouterState state) =>
      Scaffold(body: Text(routeStub(name, state.uri.queryParameters)));

  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(
        path: '/test',
        builder: (_, _) => BlocProvider<B>.value(value: bloc, child: page),
      ),
      for (final (path, name) in [
        (AppRoutes.signIn, AppRouteNames.signIn),
        (AppRoutes.signUp, AppRouteNames.signUp),
        (AppRoutes.verifyEmail, AppRouteNames.verifyEmail),
        (AppRoutes.forgotPassword, AppRouteNames.forgotPassword),
      ])
        GoRoute(
          path: path,
          name: name,
          builder: (_, state) => stub(name, state),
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
  await tester.pump();
  return router;
}
