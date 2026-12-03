import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/entities/trip.dart';

/// "24 min" or "1h 5m".
String tripDurationLabel(Duration duration, AppLocalizations l10n) =>
    duration.inHours > 0
    ? l10n.tripDurationHours(duration.inHours, duration.inMinutes % 60)
    : l10n.tripDurationMinutes(duration.inMinutes);

/// "Clifton → DHA Phase 6", or a general name without place names.
String tripTitle(Trip trip, AppLocalizations l10n) {
  final start = trip.startLabel;
  final end = trip.endLabel;
  return start != null && end != null
      ? l10n.tripRoute(start, end)
      : l10n.tripUnnamed;
}
