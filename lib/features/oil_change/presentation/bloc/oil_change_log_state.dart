part of 'oil_change_log_bloc.dart';

sealed class OilChangeLogState extends Equatable {
  const OilChangeLogState();

  @override
  List<Object?> get props => [];
}

final class OilChangeLogInitial extends OilChangeLogState {
  const OilChangeLogInitial();
}

final class OilChangeLogLoadInProgress extends OilChangeLogState {
  const OilChangeLogLoadInProgress();
}

final class OilChangeLogLoadFailure extends OilChangeLogState {
  const OilChangeLogLoadFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

final class OilChangeLogNoVehicle extends OilChangeLogState {
  const OilChangeLogNoVehicle();
}

/// The form is on screen.
sealed class OilChangeLogLoaded extends OilChangeLogState {
  const OilChangeLogLoaded(this.vehicle, [this.vehicles = const []]);

  final Vehicle vehicle;

  /// All the user's vehicles, for the picker.
  final List<Vehicle> vehicles;

  /// Whether Save may start (not while busy or once done).
  bool get acceptsSubmit =>
      this is OilChangeLogReady || this is OilChangeLogSubmitFailure;

  @override
  List<Object?> get props => [vehicle, vehicles];
}

final class OilChangeLogReady extends OilChangeLogLoaded {
  const OilChangeLogReady(super.vehicle, [super.vehicles]);
}

final class OilChangeLogSubmitInProgress extends OilChangeLogLoaded {
  const OilChangeLogSubmitInProgress(super.vehicle, [super.vehicles]);
}

final class OilChangeLogSubmitSuccess extends OilChangeLogLoaded {
  const OilChangeLogSubmitSuccess(
    super.vehicle,
    super.vehicles, {
    this.permissionDenied = false,
  });

  /// Saved, but reminders can't be shown on this device.
  final bool permissionDenied;

  @override
  List<Object?> get props => [vehicle, vehicles, permissionDenied];
}

final class OilChangeLogSubmitFailure extends OilChangeLogLoaded {
  const OilChangeLogSubmitFailure(super.vehicle, super.vehicles, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [vehicle, vehicles, failure];
}
