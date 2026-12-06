part of 'fuel_log_bloc.dart';

sealed class FuelLogEvent extends Equatable {
  const FuelLogEvent();

  @override
  List<Object?> get props => [];
}

/// First load, and Retry after a failed load.
final class FuelLogRequested extends FuelLogEvent {
  const FuelLogRequested();
}

/// Pull-to-refresh and after the form saved or deleted: reloads while keeping
/// the current entries on screen.
final class FuelLogRefreshed extends FuelLogEvent {
  const FuelLogRefreshed();
}

/// The user picked another vehicle to look at.
final class FuelLogVehicleSelected extends FuelLogEvent {
  const FuelLogVehicleSelected(this.vehicleId);

  final String vehicleId;

  @override
  List<Object?> get props => [vehicleId];
}

/// The user moved to another month.
final class FuelLogMonthChanged extends FuelLogEvent {
  const FuelLogMonthChanged(this.month);

  final DateTime month;

  @override
  List<Object?> get props => [month];
}
