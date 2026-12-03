import '../../../../core/utils/date_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_details.dart';
import '../../domain/entities/notification_type.dart';

/// The localized title and body of [notification]. Without readable details
/// the body is a general sentence for its type.
({String title, String body}) notificationText(
  AppNotification notification,
  AppLocalizations l10n,
) {
  final details = notification.details;
  return switch (notification.type) {
    NotificationType.welcome => (
      title: l10n.notificationWelcomeTitle,
      body: l10n.notificationWelcomeBody,
    ),
    NotificationType.oilChangeDue => (
      title: l10n.notificationOilTitle,
      body: switch (details) {
        OilChangeDueDetails(:final vehicleName, :final kmLeft)
            when kmLeft > 0 =>
          l10n.notificationOilBody(vehicleName, kmLeft),
        OilChangeDueDetails(:final vehicleName) => l10n.notificationOilDueBody(
          vehicleName,
        ),
        _ => l10n.notificationOilGenericBody,
      },
    ),
    NotificationType.fuelAverageImproved => (
      title: l10n.notificationFuelTitle,
      body: switch (details) {
        FuelAverageImprovedDetails(
          :final vehicleName,
          :final kmPerLitre,
          :final previousKmPerLitre,
        ) =>
          l10n.notificationFuelBody(
            vehicleName,
            kmPerLitre,
            previousKmPerLitre,
          ),
        _ => l10n.notificationFuelGenericBody,
      },
    ),
    NotificationType.tripSaved => (
      title: l10n.notificationTripTitle,
      body: switch (details) {
        TripSavedDetails(
          :final distanceKm,
          :final String startLabel,
          :final String endLabel,
        ) =>
          l10n.notificationTripRouteBody(startLabel, endLabel, distanceKm),
        TripSavedDetails(:final distanceKm) => l10n.notificationTripBody(
          distanceKm,
        ),
        _ => l10n.notificationTripGenericBody,
      },
    ),
    NotificationType.monthlySummary => (
      title: l10n.notificationSummaryTitle,
      body: switch (details) {
        MonthlySummaryDetails(:final month, :final totalSpent) =>
          l10n.notificationSummaryBody(
            AppDateFormat.month(month, l10n.localeName),
            totalSpent,
          ),
        _ => l10n.notificationSummaryGenericBody,
      },
    ),
    NotificationType.unknown => (
      title: l10n.notificationUnknownTitle,
      body: l10n.notificationUnknownBody,
    ),
  };
}

/// "Just now", "5 minutes ago" or "2 hours ago" for [createdAt] on the same
/// day as [now]; otherwise the date.
String notificationTime(
  DateTime createdAt,
  DateTime now,
  AppLocalizations l10n,
) {
  final local = createdAt.toLocal();
  if (!isSameDay(local, now)) {
    return AppDateFormat.day(local, l10n.localeName);
  }
  final age = now.difference(local);
  if (age.inMinutes < 1) return l10n.notificationJustNow;
  if (age.inHours < 1) return l10n.notificationMinutesAgo(age.inMinutes);
  return l10n.notificationHoursAgo(age.inHours);
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
