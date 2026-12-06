part of 'oil_change_log_bloc.dart';

sealed class OilChangeLogEvent extends Equatable {
  const OilChangeLogEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the form; also Retry.
final class OilChangeLogStarted extends OilChangeLogEvent {
  const OilChangeLogStarted({this.vehicleId});

  /// The vehicle the form opens for; `null` is the default vehicle.
  final String? vehicleId;

  @override
  List<Object?> get props => [vehicleId];
}

/// The user picked another vehicle for the oil change.
final class OilChangeLogVehicleSelected extends OilChangeLogEvent {
  const OilChangeLogVehicleSelected(this.vehicle);

  final Vehicle vehicle;

  @override
  List<Object?> get props => [vehicle];
}

/// The user tapped Save with a valid form.
final class OilChangeLogSubmitted extends OilChangeLogEvent {
  const OilChangeLogSubmitted({
    required this.date,
    required this.odometerKm,
    required this.cost,
    this.oilDescription,
  });

  final DateTime date;
  final int odometerKm;
  final double cost;
  final String? oilDescription;

  @override
  List<Object?> get props => [date, odometerKm, cost, oilDescription];
}
