part of 'fuel_form_bloc.dart';

sealed class FuelFormEvent extends Equatable {
  const FuelFormEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the form: empty for a new entry, or loads [entryId] to edit. Also
/// used for Retry after a failed load.
final class FuelFormStarted extends FuelFormEvent {
  const FuelFormStarted({this.entryId, this.vehicleId});

  final String? entryId;

  /// The vehicle a new entry opens for; `null` is the default vehicle.
  final String? vehicleId;

  @override
  List<Object?> get props => [entryId, vehicleId];
}

/// The user picked another vehicle for the new entry.
final class FuelFormVehicleSelected extends FuelFormEvent {
  const FuelFormVehicleSelected(this.vehicle);

  final Vehicle vehicle;

  @override
  List<Object?> get props => [vehicle];
}

/// The user tapped Save with a valid form.
final class FuelFormSubmitted extends FuelFormEvent {
  const FuelFormSubmitted(this.details);

  final FuelEntryDetails details;

  @override
  List<Object?> get props => [details];
}

/// The user confirmed deleting the entry being edited.
final class FuelFormDeleted extends FuelFormEvent {
  const FuelFormDeleted();
}
