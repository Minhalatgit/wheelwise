import 'package:equatable/equatable.dart';

import 'fuel_entry.dart';

/// One vehicle's fuel in one month.
final class FuelMonthSummary extends Equatable {
  const FuelMonthSummary({
    required this.month,
    required this.entries,
    required this.totalLitres,
    required this.totalSpent,
    this.averageKmPerLitre,
  });

  /// The first day of the month.
  final DateTime month;

  /// Newest first.
  final List<FuelEntry> entries;
  final double totalLitres;
  final double totalSpent;

  /// `null` until two full tanks give a distance to measure.
  final double? averageKmPerLitre;

  @override
  List<Object?> get props => [
    month,
    entries,
    totalLitres,
    totalSpent,
    averageKmPerLitre,
  ];
}
