import 'package:equatable/equatable.dart';

/// The data behind a notification's text. The app writes the words; the
/// database only sends these values.
sealed class NotificationDetails extends Equatable {
  const NotificationDetails();
}

final class OilChangeDueDetails extends NotificationDetails {
  const OilChangeDueDetails({required this.vehicleName, required this.kmLeft});

  final String vehicleName;

  /// Zero or less once the oil change is due or overdue.
  final int kmLeft;

  @override
  List<Object?> get props => [vehicleName, kmLeft];
}

final class FuelAverageImprovedDetails extends NotificationDetails {
  const FuelAverageImprovedDetails({
    required this.vehicleName,
    required this.kmPerLitre,
    required this.previousKmPerLitre,
  });

  final String vehicleName;
  final double kmPerLitre;
  final double previousKmPerLitre;

  @override
  List<Object?> get props => [vehicleName, kmPerLitre, previousKmPerLitre];
}

final class TripSavedDetails extends NotificationDetails {
  const TripSavedDetails({
    required this.distanceKm,
    this.tripId,
    this.startLabel,
    this.endLabel,
  });

  final double distanceKm;
  final String? tripId;
  final String? startLabel;
  final String? endLabel;

  @override
  List<Object?> get props => [distanceKm, tripId, startLabel, endLabel];
}

final class MonthlySummaryDetails extends NotificationDetails {
  const MonthlySummaryDetails({required this.month, required this.totalSpent});

  final DateTime month;
  final double totalSpent;

  @override
  List<Object?> get props => [month, totalSpent];
}
