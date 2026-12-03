part of 'vehicles_bloc.dart';

sealed class VehiclesState extends Equatable {
  const VehiclesState();

  @override
  List<Object?> get props => [];
}

final class VehiclesInitial extends VehiclesState {
  const VehiclesInitial();
}

final class VehiclesLoadInProgress extends VehiclesState {
  const VehiclesLoadInProgress();
}

final class VehiclesLoadFailure extends VehiclesState {
  const VehiclesLoadFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// A state with the vehicle list on screen.
sealed class VehiclesLoaded extends VehiclesState {
  const VehiclesLoaded(this.vehicles);

  /// Oldest first.
  final List<Vehicle> vehicles;

  @override
  List<Object?> get props => [vehicles];
}

final class VehiclesLoadSuccess extends VehiclesLoaded {
  const VehiclesLoadSuccess(super.vehicles);
}

/// Refreshing, deleting or changing the default vehicle failed; the list
/// stays on screen and a snackbar shows [failure].
final class VehiclesActionFailure extends VehiclesLoaded {
  const VehiclesActionFailure({
    required List<Vehicle> vehicles,
    required this.failure,
  }) : super(vehicles);

  final Failure failure;

  @override
  List<Object?> get props => [vehicles, failure];
}

/// [vehicle] is now the default vehicle.
final class DefaultVehicleChangeSuccess extends VehiclesLoaded {
  const DefaultVehicleChangeSuccess({
    required List<Vehicle> vehicles,
    required this.vehicle,
  }) : super(vehicles);

  final Vehicle vehicle;

  @override
  List<Object?> get props => [vehicles, vehicle];
}

final class VehicleDeleteSuccess extends VehiclesLoaded {
  const VehicleDeleteSuccess({required List<Vehicle> vehicles})
    : super(vehicles);
}
