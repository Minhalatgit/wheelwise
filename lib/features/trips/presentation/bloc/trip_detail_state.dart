part of 'trip_detail_bloc.dart';

sealed class TripDetailState extends Equatable {
  const TripDetailState();

  @override
  List<Object?> get props => [];
}

final class TripDetailInitial extends TripDetailState {
  const TripDetailInitial();
}

final class TripDetailLoadInProgress extends TripDetailState {
  const TripDetailLoadInProgress();
}

final class TripDetailLoadFailure extends TripDetailState {
  const TripDetailLoadFailure(this.tripId, this.failure);

  final String tripId;
  final Failure failure;

  @override
  List<Object?> get props => [tripId, failure];
}

sealed class TripDetailLoaded extends TripDetailState {
  const TripDetailLoaded(this.trip, this.vehicle);

  final Trip trip;
  final Vehicle? vehicle;

  @override
  List<Object?> get props => [trip, vehicle];
}

final class TripDetailLoadSuccess extends TripDetailLoaded {
  const TripDetailLoadSuccess(super.trip, super.vehicle);
}

final class TripDetailDeleteInProgress extends TripDetailLoaded {
  const TripDetailDeleteInProgress(super.trip, super.vehicle);
}

final class TripDetailDeleteSuccess extends TripDetailLoaded {
  const TripDetailDeleteSuccess(super.trip, super.vehicle);
}

final class TripDetailDeleteFailure extends TripDetailLoaded {
  const TripDetailDeleteFailure(super.trip, super.vehicle, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [trip, vehicle, failure];
}
