part of 'fuel_form_bloc.dart';

sealed class FuelFormState extends Equatable {
  const FuelFormState();

  @override
  List<Object?> get props => [];
}

final class FuelFormInitial extends FuelFormState {
  const FuelFormInitial();
}

/// Loading the vehicle (and the entry when editing).
final class FuelFormLoadInProgress extends FuelFormState {
  const FuelFormLoadInProgress();
}

final class FuelFormLoadFailure extends FuelFormState {
  const FuelFormLoadFailure({this.entryId, required this.failure});

  /// The entry to load again on Retry; `null` when adding.
  final String? entryId;
  final Failure failure;

  @override
  List<Object?> get props => [entryId, failure];
}

/// Adding, but the user has no vehicle yet.
final class FuelFormNoVehicle extends FuelFormState {
  const FuelFormNoVehicle();
}

/// The form is on screen. [entry] is `null` when adding.
sealed class FuelFormLoaded extends FuelFormState {
  const FuelFormLoaded({
    required this.vehicle,
    this.vehicles = const [],
    this.entry,
  });

  final Vehicle vehicle;

  /// All the user's vehicles, for the picker. Empty when editing, where the
  /// vehicle can't change.
  final List<Vehicle> vehicles;
  final FuelEntry? entry;

  /// Whether Save and Delete may start (not while busy or once done).
  bool get acceptsActions =>
      this is FuelFormReady || this is FuelFormSubmitFailure;

  @override
  List<Object?> get props => [vehicle, vehicles, entry];
}

final class FuelFormReady extends FuelFormLoaded {
  const FuelFormReady({required super.vehicle, super.vehicles, super.entry});
}

/// Saving or deleting.
final class FuelFormSubmitInProgress extends FuelFormLoaded {
  const FuelFormSubmitInProgress({
    required super.vehicle,
    super.vehicles,
    super.entry,
  });
}

final class FuelFormSubmitSuccess extends FuelFormLoaded {
  const FuelFormSubmitSuccess({
    required super.vehicle,
    super.vehicles,
    super.entry,
  });
}

final class FuelFormDeleteSuccess extends FuelFormLoaded {
  const FuelFormDeleteSuccess({
    required super.vehicle,
    super.vehicles,
    super.entry,
  });
}

/// Saving or deleting failed; the form keeps its values.
final class FuelFormSubmitFailure extends FuelFormLoaded {
  const FuelFormSubmitFailure({
    required super.vehicle,
    super.vehicles,
    super.entry,
    required this.failure,
  });

  final Failure failure;

  @override
  List<Object?> get props => [vehicle, vehicles, entry, failure];
}
