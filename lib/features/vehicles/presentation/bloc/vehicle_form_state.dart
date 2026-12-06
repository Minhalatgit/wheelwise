part of 'vehicle_form_bloc.dart';

sealed class VehicleFormState extends Equatable {
  const VehicleFormState();

  @override
  List<Object?> get props => [];

  /// Saving failed because the registration number is already used by
  /// another of the user's vehicles; shown on the field, not as a snackbar.
  bool get isDuplicateRegistration => switch (this) {
    VehicleFormSubmitFailure(
      failure: ValidationFailure(
        reason: ValidationReason.duplicateRegistration,
      ),
    ) =>
      true,
    _ => false,
  };
}

final class VehicleFormInitial extends VehicleFormState {
  const VehicleFormInitial();
}

/// Edit only: loading the vehicle.
final class VehicleFormLoadInProgress extends VehicleFormState {
  const VehicleFormLoadInProgress();
}

final class VehicleFormLoadFailure extends VehicleFormState {
  const VehicleFormLoadFailure({
    required this.vehicleId,
    required this.failure,
  });

  /// The vehicle to load again on Retry.
  final String vehicleId;
  final Failure failure;

  @override
  List<Object?> get props => [vehicleId, failure];
}

/// The form is on screen. [vehicle] is `null` when adding a vehicle.
sealed class VehicleFormLoaded extends VehicleFormState {
  const VehicleFormLoaded({this.vehicle});

  final Vehicle? vehicle;

  /// Whether Save and Delete may start (not while busy or once done).
  bool get acceptsActions =>
      this is VehicleFormReady || this is VehicleFormSubmitFailure;

  @override
  List<Object?> get props => [vehicle];
}

final class VehicleFormReady extends VehicleFormLoaded {
  const VehicleFormReady({super.vehicle});
}

/// Saving or deleting.
final class VehicleFormSubmitInProgress extends VehicleFormLoaded {
  const VehicleFormSubmitInProgress({super.vehicle});
}

final class VehicleFormSubmitSuccess extends VehicleFormLoaded {
  const VehicleFormSubmitSuccess({super.vehicle});
}

final class VehicleFormDeleteSuccess extends VehicleFormLoaded {
  const VehicleFormDeleteSuccess({super.vehicle});
}

/// Saving or deleting failed; the form keeps its values.
final class VehicleFormSubmitFailure extends VehicleFormLoaded {
  const VehicleFormSubmitFailure({super.vehicle, required this.failure});

  final Failure failure;

  @override
  List<Object?> get props => [vehicle, failure];
}
