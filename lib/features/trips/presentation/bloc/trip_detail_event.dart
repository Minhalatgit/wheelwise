part of 'trip_detail_bloc.dart';

sealed class TripDetailEvent extends Equatable {
  const TripDetailEvent();

  @override
  List<Object?> get props => [];
}

final class TripDetailRequested extends TripDetailEvent {
  const TripDetailRequested(this.tripId);

  final String tripId;

  @override
  List<Object?> get props => [tripId];
}

/// The user confirmed deleting the trip.
final class TripDetailDeleted extends TripDetailEvent {
  const TripDetailDeleted();
}
