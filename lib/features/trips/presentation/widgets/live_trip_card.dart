import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/active_trip.dart';
import 'trip_labels.dart';

/// Home's card for the unfinished trip; tapping opens the live trip.
class LiveTripCard extends StatelessWidget {
  const LiveTripCard({super.key, required this.trip, required this.onTap});

  final ActiveTrip trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Card(
      color: context.statusColors.successContainer,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(switch (trip.status) {
          ActiveTripStatus.recording => Icons.fiber_manual_record_rounded,
          ActiveTripStatus.interrupted => Icons.pause_circle_outline_rounded,
          ActiveTripStatus.unsaved => Icons.cloud_off_rounded,
        }),
        title: Text(switch (trip.status) {
          ActiveTripStatus.recording => l10n.homeLiveTripTitle,
          ActiveTripStatus.interrupted => l10n.tripInterrupted,
          ActiveTripStatus.unsaved => l10n.tripUnsaved,
        }),
        subtitle: Text(
          l10n.tripNotificationProgress(
            l10n.tripDistanceKm(trip.distanceKm),
            tripDurationLabel(trip.duration, l10n),
            trip.vehicleName,
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
