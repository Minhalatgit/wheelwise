part of 'oil_change_bloc.dart';

sealed class OilChangeState extends Equatable {
  const OilChangeState();

  @override
  List<Object?> get props => [];
}

final class OilChangeInitial extends OilChangeState {
  const OilChangeInitial();
}

final class OilChangeLoadInProgress extends OilChangeState {
  const OilChangeLoadInProgress();
}

/// The user has no vehicles yet.
final class OilChangeNoVehicle extends OilChangeState {
  const OilChangeNoVehicle();
}

final class OilChangeLoadFailure extends OilChangeState {
  const OilChangeLoadFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// A state with the vehicle's oil change data on screen.
sealed class OilChangeLoaded extends OilChangeState {
  const OilChangeLoaded(this.vehicle, this.vehicles, this.overview);

  /// The vehicle shown: the default one unless the user picked another.
  final Vehicle vehicle;

  /// All the user's vehicles, for the picker.
  final List<Vehicle> vehicles;
  final OilChangeOverview overview;

  @override
  List<Object?> get props => [vehicle, vehicles, overview];
}

final class OilChangeLoadSuccess extends OilChangeLoaded {
  const OilChangeLoadSuccess(super.vehicle, super.vehicles, super.overview);
}

/// A refresh, delete or settings change failed; the data stays.
final class OilChangeActionFailure extends OilChangeLoaded {
  const OilChangeActionFailure(
    super.vehicle,
    super.vehicles,
    super.overview,
    this.failure,
  );

  final Failure failure;

  @override
  List<Object?> get props => [vehicle, vehicles, overview, failure];
}

/// A reminder was turned on, but notifications are not allowed.
final class OilChangePermissionDenied extends OilChangeLoaded {
  const OilChangePermissionDenied(
    super.vehicle,
    super.vehicles,
    super.overview,
  );
}

final class OilChangeDeleteSuccess extends OilChangeLoaded {
  const OilChangeDeleteSuccess(super.vehicle, super.vehicles, super.overview);
}
