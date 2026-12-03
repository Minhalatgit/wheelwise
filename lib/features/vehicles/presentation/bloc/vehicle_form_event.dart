part of 'vehicle_form_bloc.dart';

sealed class VehicleFormEvent extends Equatable {
  const VehicleFormEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the form: empty for a new vehicle, or loads [vehicleId] to edit.
/// Also used for Retry after a failed load.
final class VehicleFormStarted extends VehicleFormEvent {
  const VehicleFormStarted({this.vehicleId});

  final String? vehicleId;

  @override
  List<Object?> get props => [vehicleId];
}

/// The user tapped Save with a valid form.
final class VehicleFormSubmitted extends VehicleFormEvent {
  const VehicleFormSubmitted(this.details);

  final VehicleDetails details;

  @override
  List<Object?> get props => [details];
}

/// The user confirmed deleting the vehicle being edited.
final class VehicleFormDeleted extends VehicleFormEvent {
  const VehicleFormDeleted();
}
