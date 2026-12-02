import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/injection.dart';
import '../../core/utils/l10n_extension.dart';
import '../../core/widgets/placeholder_page.dart';
import '../../features/help/presentation/bloc/faqs_bloc.dart';
import '../../features/help/presentation/bloc/support_form_bloc.dart';
import '../../features/help/presentation/pages/faqs_page.dart';
import '../../features/help/presentation/pages/support_form_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import 'app_shell.dart';

/// Route paths. Use these constants; never hardcode paths in widgets.
///
/// Every planned v1 route is listed here up front so parallel feature
/// branches don't edit the same lines.
abstract final class AppRoutes {
  // Bottom navigation tabs.
  static const String home = '/';
  static const String garage = '/garage';
  static const String profile = '/profile';

  /// Phase 2; the tab stays hidden until trip tracking ships.
  static const String trips = '/trips';

  // Auth.
  static const String signIn = '/sign-in';
  static const String signUp = '/sign-up';
  static const String verifyEmail = '/verify-email';
  static const String forgotPassword = '/forgot-password';

  // Full-screen routes, shown above the bottom navigation.
  static const String notifications = '/notifications';
  static const String editProfile = '/edit-profile';
  static const String vehicleNew = '/vehicles/new';
  static const String vehicleEdit = '/vehicles/:${AppRouteParams.id}/edit';
  static const String fuelLog = '/fuel';
  static const String fuelNew = '/fuel/new';
  static const String fuelEdit = '/fuel/:${AppRouteParams.id}/edit';
  static const String expenses = '/expenses';
  static const String expenseNew = '/expenses/new';
  static const String expenseEdit = '/expenses/:${AppRouteParams.id}/edit';
  static const String oilChange = '/oil-change';
  static const String oilChangeLog = '/oil-change/log';
  static const String faqs = '/faqs';
  static const String support = '/support';
  static const String deleteAccount = '/delete-account';
}

/// Route names, for `context.goNamed(...)` / `context.pushNamed(...)`.
abstract final class AppRouteNames {
  static const String home = 'home';
  static const String garage = 'garage';
  static const String profile = 'profile';
  static const String trips = 'trips';
  static const String signIn = 'signIn';
  static const String signUp = 'signUp';
  static const String verifyEmail = 'verifyEmail';
  static const String forgotPassword = 'forgotPassword';
  static const String notifications = 'notifications';
  static const String editProfile = 'editProfile';
  static const String vehicleNew = 'vehicleNew';
  static const String vehicleEdit = 'vehicleEdit';
  static const String fuelLog = 'fuelLog';
  static const String fuelNew = 'fuelNew';
  static const String fuelEdit = 'fuelEdit';
  static const String expenses = 'expenses';
  static const String expenseNew = 'expenseNew';
  static const String expenseEdit = 'expenseEdit';
  static const String oilChange = 'oilChange';
  static const String oilChangeLog = 'oilChangeLog';
  static const String faqs = 'faqs';
  static const String support = 'support';
  static const String deleteAccount = 'deleteAccount';
}

/// Path parameter names.
abstract final class AppRouteParams {
  static const String id = 'id';
}

/// Builds the app's router.
///
/// Route builders are the place to create a page's `BlocProvider` with
/// `getIt<XBloc>()`. Each feature adds its full-screen routes only inside its
/// own `_xRoutes()` function and replaces only its own tab placeholder.
/// The auth branch adds `redirect` and
/// `refreshListenable: GoRouterRefreshStream(authBloc.stream)`.
abstract final class AppRouter {
  static GoRouter create() {
    return GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              AppShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  name: AppRouteNames.home,
                  builder: (context, state) => const HomePage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.garage,
                  name: AppRouteNames.garage,
                  builder: (context, state) =>
                      PlaceholderPage(title: context.l10n.navGarage),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  name: AppRouteNames.profile,
                  builder: (context, state) =>
                      PlaceholderPage(title: context.l10n.navProfile),
                ),
              ],
            ),
          ],
        ),
        ..._authRoutes(),
        ..._profileRoutes(),
        ..._vehicleRoutes(),
        ..._fuelRoutes(),
        ..._expenseRoutes(),
        ..._oilChangeRoutes(),
        ..._notificationRoutes(),
        ..._helpRoutes(),
        ..._accountRoutes(),
      ],
    );
  }

  /// Sign in, sign up, verify email, forgot password.
  static List<RouteBase> _authRoutes() => const [];

  /// Edit profile.
  static List<RouteBase> _profileRoutes() => const [];

  /// Add / edit vehicle.
  static List<RouteBase> _vehicleRoutes() => const [];

  /// Fuel log, add / edit fuel.
  static List<RouteBase> _fuelRoutes() => const [];

  /// Expenses, add / edit expense.
  static List<RouteBase> _expenseRoutes() => const [];

  /// Oil change, log an oil change.
  static List<RouteBase> _oilChangeRoutes() => const [];

  /// Notifications inbox.
  static List<RouteBase> _notificationRoutes() => const [];

  /// FAQs, contact support.
  static List<RouteBase> _helpRoutes() => [
    GoRoute(
      path: AppRoutes.faqs,
      name: AppRouteNames.faqs,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<FaqsBloc>()..add(const FaqsRequested()),
        child: const FaqsPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.support,
      name: AppRouteNames.support,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<SupportFormBloc>(),
        child: const SupportFormPage(),
      ),
    ),
  ];

  /// Delete account.
  static List<RouteBase> _accountRoutes() => const [];
}
