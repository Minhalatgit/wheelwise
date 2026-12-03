import 'package:equatable/equatable.dart';

/// A logged oil change.
final class OilChange extends Equatable {
  const OilChange({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.odometerKm,
    required this.cost,
    this.oilDescription,
  });

  final String id;
  final String vehicleId;
  final DateTime date;
  final int odometerKm;
  final double cost;

  /// Oil brand / grade.
  final String? oilDescription;

  @override
  List<Object?> get props => [
    id,
    vehicleId,
    date,
    odometerKm,
    cost,
    oilDescription,
  ];
}
