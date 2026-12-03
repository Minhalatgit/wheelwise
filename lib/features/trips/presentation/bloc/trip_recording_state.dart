part of 'trip_recording_bloc.dart';

sealed class TripRecordingState extends Equatable {
  const TripRecordingState();

  @override
  List<Object?> get props => [];
}

/// Signed out, or not read yet.
final class TripRecordingInitial extends TripRecordingState {
  const TripRecordingInitial();
}

/// No trip is running.
final class TripIdle extends TripRecordingState {
  const TripIdle();
}

final class TripStartInProgress extends TripRecordingState {
  const TripStartInProgress();
}

/// Why location is needed, shown before the system asks.
final class TripPermissionExplanation extends TripRecordingState {
  const TripPermissionExplanation();
}

final class TripPermissionBlocked extends TripRecordingState {
  const TripPermissionBlocked(this.access);

  final LocationAccess access;

  @override
  List<Object?> get props => [access];
}

final class TripStartFailure extends TripRecordingState {
  const TripStartFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// There is an unfinished trip: recording, interrupted or waiting to upload.
final class TripInProgress extends TripRecordingState {
  const TripInProgress(this.trip, {this.isBusy = false, this.failure});

  final ActiveTrip trip;

  /// Ending, resuming or discarding.
  final bool isBusy;

  /// The last action failed; the next reading clears it.
  final Failure? failure;

  @override
  List<Object?> get props => [trip, isBusy, failure];
}

final class TripSaveSuccess extends TripRecordingState {
  const TripSaveSuccess(this.trip);

  final Trip trip;

  @override
  List<Object?> get props => [trip];
}

final class TripDiscardSuccess extends TripRecordingState {
  const TripDiscardSuccess();
}
