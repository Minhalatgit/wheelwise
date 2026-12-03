part of 'trip_history_bloc.dart';

sealed class TripHistoryState extends Equatable {
  const TripHistoryState();

  @override
  List<Object?> get props => [];
}

final class TripHistoryInitial extends TripHistoryState {
  const TripHistoryInitial();
}

final class TripHistoryLoadInProgress extends TripHistoryState {
  const TripHistoryLoadInProgress();
}

final class TripHistoryLoadFailure extends TripHistoryState {
  const TripHistoryLoadFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

final class TripHistoryNoVehicle extends TripHistoryState {
  const TripHistoryNoVehicle();
}

/// A state with trips on screen.
sealed class TripHistoryLoaded extends TripHistoryState {
  const TripHistoryLoaded(this.vehicle, this.history);

  final Vehicle vehicle;
  final TripHistory history;

  @override
  List<Object?> get props => [vehicle, history];
}

final class TripHistoryLoadSuccess extends TripHistoryLoaded {
  const TripHistoryLoadSuccess(super.vehicle, super.history);
}

final class TripHistoryRefreshFailure extends TripHistoryLoaded {
  const TripHistoryRefreshFailure(super.vehicle, super.history, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [vehicle, history, failure];
}
