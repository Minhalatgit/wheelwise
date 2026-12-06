import 'package:equatable/equatable.dart';

import 'vehicle.dart';

/// The user's vehicles and the one a screen is about.
final class VehicleSelection extends Equatable {
  const VehicleSelection({required this.selected, required this.vehicles});

  /// The vehicle the screen shows; `null` when the user has no vehicles.
  final Vehicle? selected;

  /// All the user's vehicles, oldest first, for the vehicle picker.
  final List<Vehicle> vehicles;

  @override
  List<Object?> get props => [selected, vehicles];
}
