part of 'trip_history_bloc.dart';

sealed class TripHistoryEvent extends Equatable {
  const TripHistoryEvent();

  @override
  List<Object?> get props => [];
}

/// First load, and Retry.
final class TripHistoryRequested extends TripHistoryEvent {
  const TripHistoryRequested();
}

/// Reloads while keeping the list on screen.
final class TripHistoryRefreshed extends TripHistoryEvent {
  const TripHistoryRefreshed();
}
