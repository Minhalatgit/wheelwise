import 'package:equatable/equatable.dart';

import 'home_activity.dart';
import 'oil_change_due.dart';

/// What Home shows about one vehicle. Everything is derived, nothing stored.
final class HomeDashboard extends Equatable {
  const HomeDashboard({
    required this.month,
    required this.totalSpent,
    required this.fuelLitres,
    required this.recent,
    this.tripCount = 0,
    this.distanceKm,
    this.averageKmPerLitre,
    this.oilChangeDue,
  });

  /// The first day of the current month.
  final DateTime month;

  /// This month's fuel plus expenses, in rupees.
  final double totalSpent;
  final double fuelLitres;

  /// Km driven this month by the logged odometer readings, else the recorded
  /// trips; `null` when neither tells.
  final int? distanceKm;
  final double? averageKmPerLitre;

  /// Trips started this month.
  final int tripCount;

  /// `null` while no oil change is due.
  final OilChangeDue? oilChangeDue;

  /// Newest first.
  final List<HomeActivity> recent;

  @override
  List<Object?> get props => [
    month,
    totalSpent,
    fuelLitres,
    distanceKm,
    averageKmPerLitre,
    oilChangeDue,
    recent,
    tripCount,
  ];
}
