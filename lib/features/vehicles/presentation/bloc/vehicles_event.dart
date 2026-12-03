part of 'vehicles_bloc.dart';

sealed class VehiclesEvent extends Equatable {
  const VehiclesEvent();

  @override
  List<Object?> get props => [];
}

/// Starts (or restarts) the vehicles subscription.
sealed class VehiclesSubscriptionEvent extends VehiclesEvent {
  const VehiclesSubscriptionEvent();
}

/// First load, and Retry after a failed load.
final class VehiclesRequested extends VehiclesSubscriptionEvent {
  const VehiclesRequested();
}

/// Pull-to-refresh: reloads while keeping the current list on screen.
final class VehiclesRefreshed extends VehiclesSubscriptionEvent {
  const VehiclesRefreshed();
}

/// The user tapped a vehicle card to make it the default vehicle.
final class DefaultVehicleSelected extends VehiclesEvent {
  const DefaultVehicleSelected(this.vehicle);

  final Vehicle vehicle;

  @override
  List<Object?> get props => [vehicle];
}

/// The user confirmed deleting a vehicle.
final class VehicleDeleted extends VehiclesEvent {
  const VehicleDeleted(this.vehicle);

  final Vehicle vehicle;

  @override
  List<Object?> get props => [vehicle];
}
