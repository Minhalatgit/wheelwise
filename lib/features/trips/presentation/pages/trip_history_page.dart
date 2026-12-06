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
import '../../../vehicles/presentation/widgets/vehicle_labels.dart';
import '../../domain/entities/trip.dart';
import '../../domain/entities/trip_history.dart';
import '../bloc/trip_history_bloc.dart';
import '../bloc/trip_recording_bloc.dart';
import '../widgets/trip_figure.dart';
import '../widgets/trip_labels.dart';

/// The Trips tab: this week's totals and every trip, grouped by day.
class TripHistoryPage extends StatefulWidget {
  const TripHistoryPage({super.key, this.clock = DateTime.now});

  /// For "Today"; tests pass a fixed value.
  final DateTime Function() clock;

  @override
  State<TripHistoryPage> createState() => _TripHistoryPageState();
}

class _TripHistoryPageState extends State<TripHistoryPage> {
  bool? _tabActive;

  /// Reloads when the user comes back to the tab (hidden tabs have their
  /// tickers stopped).
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (_tabActive == false && active) _refresh();
    _tabActive = active;
  }

  void _refresh() =>
      context.read<TripHistoryBloc>().add(const TripHistoryRefreshed());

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

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tripsTitle),
        actions: [
          IconButton(
            tooltip: l10n.tripSettingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _open(AppRouteNames.tripSettings),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocListener<TripRecordingBloc, TripRecordingState>(
          listenWhen: (_, state) => state is TripSaveSuccess,
          listener: (context, _) => _refresh(),
          child: BlocConsumer<TripHistoryBloc, TripHistoryState>(
            listener: (context, state) {
              if (state case TripHistoryRefreshFailure(:final failure)) {
                context.showAppSnackBar(failure.localizedMessage(l10n));
              }
            },
            builder: (context, state) => switch (state) {
              TripHistoryInitial() ||
              TripHistoryLoadInProgress() => const LoadingView(),
              TripHistoryLoadFailure(:final failure) => ErrorView(
                failure: failure,
                onRetry: () => context.read<TripHistoryBloc>().add(
                  const TripHistoryRequested(),
                ),
              ),
              TripHistoryNoVehicle() => EmptyView(
                message: l10n.tripNoVehicle,
                icon: Icons.directions_car_outlined,
                actionLabel: l10n.vehicleAddAction,
                onAction: () => _open(AppRouteNames.vehicleNew),
              ),
              TripHistoryLoaded() => _history(state),
            },
          ),
        ),
      ),
    );
  }

  Widget _history(TripHistoryLoaded state) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final spacing = context.spacing;
    final history = state.history;
    final today = DateOnly.of(widget.clock());
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    String dayLabel(DateTime day) => day == today
        ? l10n.homeToday
        : day == yesterday
        ? l10n.homeYesterday
        : AppDateFormat.day(day, l10n.localeName);

    return RefreshIndicator.adaptive(
      onRefresh: () async => _refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(spacing.md),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Chip(label: Text(state.vehicle.displayName(l10n))),
          ),
          SizedBox(height: spacing.sm),
          _Week(history),
          SizedBox(height: spacing.md),
          // While a trip is unfinished the button leads back to it.
          BlocSelector<TripRecordingBloc, TripRecordingState, bool>(
            selector: (s) => s is TripInProgress,
            builder: (context, running) => FilledButton.icon(
              onPressed: running
                  ? () => _open(AppRouteNames.liveTrip)
                  : _startTrip,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(running ? l10n.tripLiveTitle : l10n.tripStartAction),
            ),
          ),
          SizedBox(height: spacing.md),
          if (history.isEmpty)
            EmptyView(
              message: l10n.tripHistoryEmpty,
              icon: Icons.route_outlined,
            ),
          for (final day in history.days) ...[
            Padding(
              padding: EdgeInsets.symmetric(vertical: spacing.sm),
              child: Text(
                dayLabel(day.date),
                style: theme.textTheme.titleSmall,
              ),
            ),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [for (final trip in day.trips) _row(trip)],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(Trip trip) {
    final l10n = context.l10n;
    return ListTile(
      key: ValueKey(trip.id),
      title: Text(tripTitle(trip, l10n)),
      subtitle: Text(
        l10n.tripRowSubtitle(
          l10n.tripDistanceKm(trip.distanceKm),
          tripDurationLabel(trip.duration, l10n),
        ),
      ),
      trailing: Text(
        AppDateFormat.time(trip.startedAt.toLocal(), l10n.localeName),
      ),
      onTap: () => _open(AppRouteNames.tripDetail, id: trip.id),
    );
  }
}

class _Week extends StatelessWidget {
  const _Week(this.history);

  final TripHistory history;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.md),
        child: Wrap(
          spacing: spacing.lg,
          runSpacing: spacing.sm,
          alignment: WrapAlignment.spaceBetween,
          children: [
            TripFigure(
              label: l10n.tripThisWeek,
              value: l10n.tripCount(history.weekTrips),
            ),
            TripFigure(
              label: l10n.tripDistanceLabel,
              value: l10n.tripDistanceKm(history.weekDistanceM / 1000),
            ),
            TripFigure(
              label: l10n.tripDriveTimeLabel,
              value: tripDurationLabel(history.weekDuration, l10n),
            ),
          ],
        ),
      ),
    );
  }
}
