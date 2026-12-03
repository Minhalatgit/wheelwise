part of 'fuel_form_bloc.dart';

sealed class FuelFormEvent extends Equatable {
  const FuelFormEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the form: empty for a new entry, or loads [entryId] to edit. Also
/// used for Retry after a failed load.
final class FuelFormStarted extends FuelFormEvent {
  const FuelFormStarted({this.entryId});

  final String? entryId;

  @override
  List<Object?> get props => [entryId];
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
