import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../notifications/presentation/bloc/notification_badge_bloc.dart';
import '../../../trips/presentation/bloc/trip_recording_bloc.dart';
import '../../../trips/presentation/widgets/live_trip_card.dart';
import '../../domain/entities/home_activity.dart';
import '../bloc/home_bloc.dart';
import '../widgets/home_activity_list.dart';
import '../widgets/home_header.dart';
import '../widgets/home_month_summary.dart';
import '../widgets/home_oil_due_card.dart';
import '../widgets/home_quick_actions.dart';
import '../widgets/home_section_header.dart';
import '../widgets/home_vehicle_card.dart';

/// The dashboard of the default vehicle.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.clock = DateTime.now});

  /// For the greeting and "Today"; tests pass a fixed value.
  final DateTime Function() clock;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool? _tabActive;

  /// The tab shell stops the tickers of hidden tabs, so this notices the user
  /// coming back to Home, where data may have changed elsewhere.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (_tabActive == false && active) _refresh();
    _tabActive = active;
  }

  void _refresh() {
    context.read<HomeBloc>().add(const HomeRefreshed());
    context.read<NotificationBadgeBloc>().add(
      const NotificationBadgeRequested(),
    );
  }

  /// Opens a screen and reloads once the user is back.
  Future<void> _open(String name, {String? id}) async {
    await context.pushNamed<Object?>(
      name,
      pathParameters: {AppRouteParams.id: ?id},
    );
    if (mounted) _refresh();
  }

  void _startTrip() {
    context.read<TripRecordingBloc>().add(const TripStartRequested());
    _open(AppRouteNames.liveTrip);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = widget.clock();

    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<HomeBloc, HomeState>(
          listener: (context, state) {
            if (state case HomeRefreshFailure(:final failure)) {
              context.showAppSnackBar(failure.localizedMessage(l10n));
            }
          },
          builder: (context, state) => Column(
            children: [
              BlocBuilder<NotificationBadgeBloc, NotificationBadgeState>(
                builder: (context, badge) => HomeHeader(
                  now: now,
                  firstName: state.firstName,
                  unreadCount: badge.unreadCount,
                  onNotifications: () => _open(AppRouteNames.notifications),
                ),
              ),
              BlocBuilder<TripRecordingBloc, TripRecordingState>(
                builder: (context, trip) => switch (trip) {
                  TripInProgress(:final trip) => Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.spacing.md,
                    ),
                    child: LiveTripCard(
                      trip: trip,
                      onTap: () => _open(AppRouteNames.liveTrip),
                    ),
                  ),
                  _ => const SizedBox.shrink(),
                },
              ),
              Expanded(child: _body(state, now)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(HomeState state, DateTime now) {
    final l10n = context.l10n;
    return switch (state) {
      HomeInitial() || HomeLoadInProgress() => const LoadingView(),
      HomeLoadFailure(:final failure) => ErrorView(
        failure: failure,
        onRetry: () => context.read<HomeBloc>().add(const HomeRequested()),
      ),
      HomeNoVehicle() => EmptyView(
        message: l10n.homeNoVehicle,
        icon: Icons.directions_car_outlined,
        actionLabel: l10n.vehicleAddAction,
        onAction: () => _open(AppRouteNames.vehicleNew),
      ),
      HomeLoaded() => _dashboard(state, now),
    };
  }

  Widget _dashboard(HomeLoaded state, DateTime now) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final dashboard = state.dashboard;
    final due = dashboard.oilChangeDue;

    return RefreshIndicator(
      onRefresh: () async => _refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HomeVehicleCard(
              vehicle: state.vehicle,
              averageKmPerLitre: dashboard.averageKmPerLitre,
              onSwitch: () => context.goNamed(AppRouteNames.garage),
            ),
            if (due != null) ...[
              SizedBox(height: spacing.sm),
              HomeOilDueCard(
                due: due,
                onTap: () => _open(AppRouteNames.oilChange),
              ),
            ],
            SizedBox(height: spacing.md),
            HomeQuickActions(
              onAddFuel: () => _open(AppRouteNames.fuelNew),
              onAddExpense: () => _open(AppRouteNames.expenseNew),
              onStartTrip: _startTrip,
              onOilChange: () => _open(AppRouteNames.oilChange),
            ),
            SizedBox(height: spacing.md),
            HomeSectionHeader(
              title: AppDateFormat.month(dashboard.month, l10n.localeName),
              actionLabel: l10n.homeSeeExpenses,
              onAction: () => _open(AppRouteNames.expenses),
            ),
            HomeMonthSummary(dashboard: dashboard),
            SizedBox(height: spacing.md),
            HomeSectionHeader(
              title: l10n.homeRecent,
              actionLabel: l10n.fuelLogTitle,
              onAction: () => _open(AppRouteNames.fuelLog),
            ),
            HomeActivityList(
              items: dashboard.recent,
              today: now,
              onTap: (item) => switch (item) {
                FuelActivity(:final entry) => _open(
                  AppRouteNames.fuelEdit,
                  id: entry.id,
                ),
                ExpenseActivity(:final expense) => _open(
                  AppRouteNames.expenseEdit,
                  id: expense.id,
                ),
                TripActivity(:final trip) => _open(
                  AppRouteNames.tripDetail,
                  id: trip.id,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
