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
  const OilChangeLogLoaded(this.vehicle);

  final Vehicle vehicle;

  /// Whether Save may start (not while busy or once done).
  bool get acceptsSubmit =>
      this is OilChangeLogReady || this is OilChangeLogSubmitFailure;

  @override
  List<Object?> get props => [vehicle];
}

final class OilChangeLogReady extends OilChangeLogLoaded {
  const OilChangeLogReady(super.vehicle);
}

final class OilChangeLogSubmitInProgress extends OilChangeLogLoaded {
  const OilChangeLogSubmitInProgress(super.vehicle);
}

final class OilChangeLogSubmitSuccess extends OilChangeLogLoaded {
  const OilChangeLogSubmitSuccess(
    super.vehicle, {
    this.permissionDenied = false,
  });

  /// Saved, but reminders can't be shown on this device.
  final bool permissionDenied;

  @override
  List<Object?> get props => [vehicle, permissionDenied];
}

final class OilChangeLogSubmitFailure extends OilChangeLogLoaded {
  const OilChangeLogSubmitFailure(super.vehicle, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [vehicle, failure];
}
