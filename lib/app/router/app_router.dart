import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/di/injection.dart';
import '../../features/account/presentation/bloc/delete_account_bloc.dart';
import '../../features/account/presentation/pages/delete_account_page.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/forgot_password_bloc.dart';
import '../../features/auth/presentation/bloc/sign_in_bloc.dart';
import '../../features/auth/presentation/bloc/sign_up_bloc.dart';
import '../../features/auth/presentation/bloc/verify_email_bloc.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/sign_in_page.dart';
import '../../features/auth/presentation/pages/sign_up_page.dart';
import '../../features/auth/presentation/pages/verify_email_page.dart';
import '../../features/expenses/presentation/bloc/expense_form_bloc.dart';
import '../../features/expenses/presentation/bloc/expenses_bloc.dart';
import '../../features/expenses/presentation/pages/expense_form_page.dart';
import '../../features/expenses/presentation/pages/expenses_page.dart';
import '../../features/fuel/presentation/bloc/fuel_form_bloc.dart';
import '../../features/fuel/presentation/bloc/fuel_log_bloc.dart';
import '../../features/fuel/presentation/pages/fuel_form_page.dart';
import '../../features/fuel/presentation/pages/fuel_log_page.dart';
import '../../features/help/presentation/bloc/faqs_bloc.dart';
import '../../features/help/presentation/bloc/support_form_bloc.dart';
import '../../features/help/presentation/pages/faqs_page.dart';
import '../../features/help/presentation/pages/support_form_page.dart';
import '../../features/home/presentation/bloc/home_bloc.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/notifications/presentation/bloc/notification_badge_bloc.dart';
import '../../features/notifications/presentation/bloc/notifications_bloc.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/oil_change/presentation/bloc/oil_change_bloc.dart';
import '../../features/oil_change/presentation/bloc/oil_change_log_bloc.dart';
import '../../features/oil_change/presentation/pages/oil_change_log_page.dart';
import '../../features/oil_change/presentation/pages/oil_change_page.dart';
import '../../features/profile/presentation/bloc/edit_profile_bloc.dart';
import '../../features/profile/presentation/bloc/profile_bloc.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/vehicles/presentation/bloc/vehicle_catalog_bloc.dart';
import '../../features/vehicles/presentation/bloc/vehicle_form_bloc.dart';
import '../../features/vehicles/presentation/bloc/vehicles_bloc.dart';
import '../../features/vehicles/presentation/pages/vehicle_form_page.dart';
import '../../features/vehicles/presentation/pages/vehicles_page.dart';
import '../../features/trips/presentation/bloc/trip_detail_bloc.dart';
import '../../features/trips/presentation/bloc/trip_history_bloc.dart';
import '../../features/trips/presentation/bloc/trip_settings_bloc.dart';
import '../../features/trips/presentation/pages/live_trip_page.dart';
import '../../features/trips/presentation/pages/trip_detail_page.dart';
import '../../features/trips/presentation/pages/trip_history_page.dart';
import '../../features/trips/presentation/pages/trip_settings_page.dart';
import '../config/app_info.dart';
import '../config/env.dart';
import 'app_shell.dart';
import 'go_router_refresh_stream.dart';

/// Route paths. Use these constants; never hardcode paths in widgets.
///
/// Every planned v1 route is listed here up front so parallel feature
/// branches don't edit the same lines.
abstract final class AppRoutes {
  // Bottom navigation tabs.
  static const String home = '/';
  static const String garage = '/garage';
  static const String profile = '/profile';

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
  static const String liveTrip = '/trips/live';
  static const String tripSettings = '/trips/settings';
  static const String tripDetail = '/trips/:${AppRouteParams.id}';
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
  static const String liveTrip = 'liveTrip';
  static const String tripSettings = 'tripSettings';
  static const String tripDetail = 'tripDetail';
}

/// Path and query parameter names.
abstract final class AppRouteParams {
  static const String id = 'id';

  /// Query parameter: the email on verify email (required) and forgot
  /// password (optional pre-fill).
  static const String email = 'email';

  /// Query parameter on the add forms (fuel, expense, oil change): the id of
  /// the vehicle the form opens for; without it, the default vehicle.
  static const String vehicle = 'vehicle';
}

/// Builds the app's router.
///
/// Route builders are the place to create a page's `BlocProvider` with
/// `getIt<XBloc>()`. Each feature adds its full-screen routes only inside its
/// own `_xRoutes()` function and replaces only its own tab placeholder.
///
/// [authBloc] gates the app: its state drives [authRedirect], re-run on every
/// auth change through [GoRouterRefreshStream].
abstract final class AppRouter {
  static GoRouter create({required AuthBloc authBloc}) {
    return GoRouter(
      initialLocation: AppRoutes.home,
      refreshListenable: GoRouterRefreshStream(authBloc.stream),
      redirect: (context, state) =>
          authRedirect(authBloc.state, state.matchedLocation),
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
                  builder: (context, state) => MultiBlocProvider(
                    providers: [
                      BlocProvider(
                        create: (_) =>
                            getIt<HomeBloc>()..add(const HomeRequested()),
                      ),
                      BlocProvider(
                        create: (_) =>
                            getIt<NotificationBadgeBloc>()
                              ..add(const NotificationBadgeRequested()),
                      ),
                    ],
                    child: const HomePage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.garage,
                  name: AppRouteNames.garage,
                  builder: (context, state) => BlocProvider(
                    create: (_) =>
                        getIt<VehiclesBloc>()..add(const VehiclesRequested()),
                    child: const VehiclesPage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.trips,
                  name: AppRouteNames.trips,
                  builder: (context, state) => BlocProvider(
                    create: (_) =>
                        getIt<TripHistoryBloc>()
                          ..add(const TripHistoryRequested()),
                    child: const TripHistoryPage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  name: AppRouteNames.profile,
                  builder: (context, state) => MultiBlocProvider(
                    providers: [
                      BlocProvider(
                        create: (_) =>
                            getIt<ProfileBloc>()..add(const ProfileRequested()),
                      ),
                      BlocProvider(
                        create: (_) =>
                            getIt<NotificationBadgeBloc>()
                              ..add(const NotificationBadgeRequested()),
                      ),
                    ],
                    child: const ProfilePage(appVersion: AppInfo.version),
                  ),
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
        ..._tripRoutes(),
      ],
    );
  }

  /// Routes a signed-out user may open.
  static const _authLocations = {
    AppRoutes.signIn,
    AppRoutes.signUp,
    AppRoutes.verifyEmail,
    AppRoutes.forgotPassword,
  };

  /// Where to send the user for [auth] when they open [location], or `null`
  /// to stay.
  ///
  /// * Not known yet (app start): stay; the first value arrives right away.
  /// * Signed out: only the auth routes; anything else goes to Sign in.
  /// * Signed in: auth routes go Home, except Forgot password, which signs
  ///   the user in with the reset code before they choose the new password.
  static String? authRedirect(AuthState auth, String location) {
    final onAuthRoute = _authLocations.contains(location);
    return switch (auth) {
      AuthInitial() => null,
      AuthUnauthenticated() => onAuthRoute ? null : AppRoutes.signIn,
      AuthAuthenticated() || AuthSignOutFailure() =>
        onAuthRoute && location != AppRoutes.forgotPassword
            ? AppRoutes.home
            : null,
    };
  }

  /// Sign in, sign up, verify email, forgot password.
  static List<RouteBase> _authRoutes() => [
    GoRoute(
      path: AppRoutes.signIn,
      name: AppRouteNames.signIn,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<SignInBloc>(),
        child: const SignInPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.signUp,
      name: AppRouteNames.signUp,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<SignUpBloc>(),
        child: const SignUpPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.verifyEmail,
      name: AppRouteNames.verifyEmail,
      // Without an email there is nothing to verify.
      redirect: (context, state) =>
          (state.uri.queryParameters[AppRouteParams.email] ?? '').isEmpty
          ? AppRoutes.signIn
          : null,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<VerifyEmailBloc>(),
        child: VerifyEmailPage(
          email: state.uri.queryParameters[AppRouteParams.email]!,
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      name: AppRouteNames.forgotPassword,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<ForgotPasswordBloc>(),
        child: ForgotPasswordPage(
          initialEmail: state.uri.queryParameters[AppRouteParams.email] ?? '',
        ),
      ),
    ),
  ];

  /// Edit profile.
  static List<RouteBase> _profileRoutes() => [
    GoRoute(
      path: AppRoutes.editProfile,
      name: AppRouteNames.editProfile,
      builder: (context, state) => BlocProvider(
        create: (_) =>
            getIt<EditProfileBloc>()..add(const EditProfileStarted()),
        child: const EditProfilePage(),
      ),
    ),
  ];

  /// Add / edit vehicle.
  static List<RouteBase> _vehicleRoutes() => [
    GoRoute(
      path: AppRoutes.vehicleNew,
      name: AppRouteNames.vehicleNew,
      builder: (context, state) => _vehicleFormPage(),
    ),
    GoRoute(
      path: AppRoutes.vehicleEdit,
      name: AppRouteNames.vehicleEdit,
      builder: (context, state) =>
          _vehicleFormPage(vehicleId: state.pathParameters[AppRouteParams.id]),
    ),
  ];

  static Widget _vehicleFormPage({String? vehicleId}) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            getIt<VehicleFormBloc>()
              ..add(VehicleFormStarted(vehicleId: vehicleId)),
      ),
      BlocProvider(
        create: (_) =>
            getIt<VehicleCatalogBloc>()..add(const VehicleCatalogRequested()),
      ),
    ],
    child: const VehicleFormPage(),
  );

  /// Fuel log, add / edit fuel.
  static List<RouteBase> _fuelRoutes() => [
    GoRoute(
      path: AppRoutes.fuelLog,
      name: AppRouteNames.fuelLog,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<FuelLogBloc>()..add(const FuelLogRequested()),
        child: const FuelLogPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.fuelNew,
      name: AppRouteNames.fuelNew,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<FuelFormBloc>()
          ..add(
            FuelFormStarted(
              vehicleId: state.uri.queryParameters[AppRouteParams.vehicle],
            ),
          ),
        child: const FuelFormPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.fuelEdit,
      name: AppRouteNames.fuelEdit,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<FuelFormBloc>()
          ..add(
            FuelFormStarted(entryId: state.pathParameters[AppRouteParams.id]),
          ),
        child: const FuelFormPage(),
      ),
    ),
  ];

  /// Expenses, add / edit expense.
  static List<RouteBase> _expenseRoutes() => [
    GoRoute(
      path: AppRoutes.expenses,
      name: AppRouteNames.expenses,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<ExpensesBloc>()..add(const ExpensesRequested()),
        child: const ExpensesPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.expenseNew,
      name: AppRouteNames.expenseNew,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<ExpenseFormBloc>()
          ..add(
            ExpenseFormStarted(
              vehicleId: state.uri.queryParameters[AppRouteParams.vehicle],
            ),
          ),
        child: const ExpenseFormPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.expenseEdit,
      name: AppRouteNames.expenseEdit,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<ExpenseFormBloc>()
          ..add(
            ExpenseFormStarted(
              expenseId: state.pathParameters[AppRouteParams.id],
            ),
          ),
        child: const ExpenseFormPage(),
      ),
    ),
  ];

  /// Oil change, log an oil change.
  static List<RouteBase> _oilChangeRoutes() => [
    GoRoute(
      path: AppRoutes.oilChange,
      name: AppRouteNames.oilChange,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<OilChangeBloc>()..add(const OilChangeRequested()),
        child: const OilChangePage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.oilChangeLog,
      name: AppRouteNames.oilChangeLog,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<OilChangeLogBloc>()
          ..add(
            OilChangeLogStarted(
              vehicleId: state.uri.queryParameters[AppRouteParams.vehicle],
            ),
          ),
        child: const OilChangeLogPage(),
      ),
    ),
  ];

  /// Notifications inbox.
  static List<RouteBase> _notificationRoutes() => [
    GoRoute(
      path: AppRoutes.notifications,
      name: AppRouteNames.notifications,
      builder: (context, state) => BlocProvider(
        create: (_) =>
            getIt<NotificationsBloc>()..add(const NotificationsRequested()),
        child: const NotificationsPage(),
      ),
    ),
  ];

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
  static List<RouteBase> _accountRoutes() => [
    GoRoute(
      path: AppRoutes.deleteAccount,
      name: AppRouteNames.deleteAccount,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<DeleteAccountBloc>(),
        child: const DeleteAccountPage(),
      ),
    ),
  ];

  /// Live trip, trip settings, trip detail.
  static List<RouteBase> _tripRoutes() => [
    GoRoute(
      path: AppRoutes.liveTrip,
      name: AppRouteNames.liveTrip,
      builder: (context, state) =>
          LiveTripPage(isMapAvailable: Env.mapboxAccessToken != null),
    ),
    GoRoute(
      path: AppRoutes.tripSettings,
      name: AppRouteNames.tripSettings,
      builder: (context, state) => BlocProvider(
        create: (_) =>
            getIt<TripSettingsBloc>()..add(const TripSettingsRequested()),
        child: const TripSettingsPage(),
      ),
    ),
    // After the fixed paths, which it would otherwise match.
    GoRoute(
      path: AppRoutes.tripDetail,
      name: AppRouteNames.tripDetail,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<TripDetailBloc>()
          ..add(TripDetailRequested(state.pathParameters[AppRouteParams.id]!)),
        child: TripDetailPage(isMapAvailable: Env.mapboxAccessToken != null),
      ),
    ),
  ];
}
