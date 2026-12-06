part of 'fuel_log_bloc.dart';

sealed class FuelLogState extends Equatable {
  const FuelLogState(this.month);

  /// The first day of the month shown.
  final DateTime month;

  @override
  List<Object?> get props => [month];
}

final class FuelLogInitial extends FuelLogState {
  const FuelLogInitial(super.month);
}

final class FuelLogLoadInProgress extends FuelLogState {
  const FuelLogLoadInProgress(super.month);
}

final class FuelLogLoadFailure extends FuelLogState {
  const FuelLogLoadFailure(super.month, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [month, failure];
}

/// The user has no vehicle yet.
final class FuelLogNoVehicle extends FuelLogState {
  const FuelLogNoVehicle(super.month);
}

/// A state with a month's fuel on screen.
sealed class FuelLogLoaded extends FuelLogState {
  FuelLogLoaded({
    required this.vehicle,
    required this.vehicles,
    required this.summary,
  }) : super(summary.month);

  /// The vehicle shown: the default one unless the user picked another.
  final Vehicle vehicle;

  /// All the user's vehicles, for the picker.
  final List<Vehicle> vehicles;
  final FuelMonthSummary summary;

  @override
  List<Object?> get props => [month, vehicle, vehicles, summary];
}

final class FuelLogLoadSuccess extends FuelLogLoaded {
  FuelLogLoadSuccess({
    required super.vehicle,
    required super.vehicles,
    required super.summary,
  });
}

/// Refreshing failed; the old data stays and a snackbar shows [failure].
final class FuelLogRefreshFailure extends FuelLogLoaded {
  FuelLogRefreshFailure({
    required super.vehicle,
    required super.vehicles,
    required super.summary,
    required this.failure,
  });

  final Failure failure;

  @override
  List<Object?> get props => [month, vehicle, vehicles, summary, failure];
}
