import 'package:go_router/go_router.dart';

import '../../features/home/presentation/pages/home_page.dart';

/// Route paths. Use these constants; never hardcode paths in widgets.
abstract final class AppRoutes {
  static const String home = '/';
}

/// Route names, for `context.goNamed(...)`.
abstract final class AppRouteNames {
  static const String home = 'home';
}

/// Builds the app's router.
///
/// Route builders are the place to create a page's `BlocProvider` with
/// `getIt<XBloc>()`. When auth exists, add `redirect` and
/// `refreshListenable: GoRouterRefreshStream(authBloc.stream)` here.
abstract final class AppRouter {
  static GoRouter create() {
    return GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(
          path: AppRoutes.home,
          name: AppRouteNames.home,
          builder: (context, state) => const HomePage(),
        ),
      ],
    );
  }
}
