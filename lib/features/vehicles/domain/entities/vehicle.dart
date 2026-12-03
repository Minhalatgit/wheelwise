import 'package:equatable/equatable.dart';

import 'fuel_type.dart';
import 'vehicle_type.dart';

/// A vehicle in the user's garage.
final class Vehicle extends Equatable {
  const Vehicle({
    required this.id,
    required this.type,
    required this.make,
    required this.model,
    required this.year,
    required this.registrationNo,
    required this.fuelType,
    required this.odometerKm,
    required this.oilIntervalKm,
    required this.isDefault,
    required this.createdAt,
  });

  final String id;
  final VehicleType type;
  final String make;
  final String model;
  final int year;
  final String registrationNo;
  final FuelType fuelType;

  /// Current odometer reading in km. Database triggers raise it when a
  /// higher reading is logged (fuel, expense, oil change).
  final int odometerKm;
  final int oilIntervalKm;

  /// The vehicle used by Home, fuel, expenses, oil change and trips. A user
  /// with vehicles always has exactly one default vehicle.
  final bool isDefault;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    type,
    make,
    model,
    year,
    registrationNo,
    fuelType,
    odometerKm,
    oilIntervalKm,
    isDefault,
    createdAt,
  ];
}
