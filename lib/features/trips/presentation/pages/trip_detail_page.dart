import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../vehicles/presentation/widgets/vehicle_labels.dart';
import '../bloc/trip_detail_bloc.dart';
import '../widgets/trip_figure.dart';
import '../widgets/trip_labels.dart';
import '../widgets/trip_map.dart';

class TripDetailPage extends StatelessWidget {
  const TripDetailPage({super.key, required this.isMapAvailable});

  final bool isMapAvailable;

  Future<void> _delete(BuildContext context) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.tripDeleteTitle,
      message: l10n.tripDeleteMessage,
      confirmLabel: l10n.commonDelete,
    );
    if (confirmed && context.mounted) {
      context.read<TripDetailBloc>().add(const TripDetailDeleted());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tripDetailTitle)),
      body: SafeArea(
        child: BlocConsumer<TripDetailBloc, TripDetailState>(
          listener: (context, state) {
            switch (state) {
              case TripDetailDeleteSuccess():
                context.showAppSnackBar(l10n.tripDeleted);
                context.canPop()
                    ? context.pop(true)
                    : context.goNamed(AppRouteNames.trips);
              case TripDetailDeleteFailure(:final failure):
                context.showAppSnackBar(failure.localizedMessage(l10n));
              default:
                break;
            }
          },
          builder: (context, state) => switch (state) {
            TripDetailInitial() ||
            TripDetailLoadInProgress() => const LoadingView(),
            TripDetailLoadFailure(:final tripId, :final failure) => ErrorView(
              failure: failure,
              onRetry: () => context.read<TripDetailBloc>().add(
                TripDetailRequested(tripId),
              ),
            ),
            TripDetailLoaded() => _detail(context, state),
          },
        ),
      ),
    );
  }

  Widget _detail(BuildContext context, TripDetailLoaded state) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final spacing = context.spacing;
    final trip = state.trip;
    final vehicle = state.vehicle;
    final busy = state is TripDetailDeleteInProgress;

    String when(DateTime time) => l10n.tripRowSubtitle(
      AppDateFormat.day(time.toLocal(), l10n.localeName),
      AppDateFormat.time(time.toLocal(), l10n.localeName),
    );
    Widget row(String label, String? place, DateTime time) => ListTile(
      title: Text(label),
      subtitle: Text(
        place == null ? when(time) : l10n.tripPlaceAndTime(place, when(time)),
      ),
    );

    return ListView(
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: TripMap(
            route: trip.route,
            isAvailable: isMapAvailable,
            unavailableMessage: l10n.tripMapUnavailableSaved,
            emptyMessage: l10n.tripMapNoRoute,
          ),
        ),
        Padding(
          padding: EdgeInsets.all(spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tripTitle(trip, l10n), style: theme.textTheme.titleLarge),
              SizedBox(height: spacing.md),
              Wrap(
                spacing: spacing.lg,
                runSpacing: spacing.sm,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  TripFigure(
                    label: l10n.tripDistanceLabel,
                    value: l10n.tripDistanceKm(trip.distanceKm),
                  ),
                  TripFigure(
                    label: l10n.tripDurationLabel,
                    value: tripDurationLabel(trip.duration, l10n),
                  ),
                  TripFigure(
                    label: l10n.tripAverageSpeedLabel,
                    value: l10n.tripSpeedKmh(trip.averageSpeedKmh.round()),
                  ),
                ],
              ),
              SizedBox(height: spacing.md),
              Card(
                child: Column(
                  children: [
                    row(l10n.tripStartedLabel, trip.startLabel, trip.startedAt),
                    row(l10n.tripEndedLabel, trip.endLabel, trip.endedAt),
                    if (vehicle != null)
                      ListTile(
                        title: Text(l10n.tripVehicleLabel),
                        subtitle: Text(vehicle.displayName(l10n)),
                      ),
                  ],
                ),
              ),
              SizedBox(height: spacing.md),
              OutlinedButton.icon(
                onPressed: busy ? null : () => _delete(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(l10n.tripDeleteAction),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
