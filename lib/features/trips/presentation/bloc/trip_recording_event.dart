part of 'trip_recording_bloc.dart';

sealed class TripRecordingEvent extends Equatable {
  const TripRecordingEvent();

  @override
  List<Object?> get props => [];
}

/// Starting and stopping the watch of the unfinished trip.
sealed class TripRecordingWatchEvent extends TripRecordingEvent {
  const TripRecordingWatchEvent();
}

/// A user is signed in: show their unfinished trip, if any.
final class TripRecordingStarted extends TripRecordingWatchEvent {
  const TripRecordingStarted();
}

/// Signed out: recording stops; the buffered trip is kept.
final class TripRecordingStopped extends TripRecordingWatchEvent {
  const TripRecordingStopped();
}

/// Something the user did.
sealed class TripRecordingActionEvent extends TripRecordingEvent {
  const TripRecordingActionEvent();
}

/// "Start trip" was tapped.
final class TripStartRequested extends TripRecordingActionEvent {
  const TripStartRequested();
}

/// The user read why location is needed and wants to be asked.
final class TripPermissionRequested extends TripRecordingActionEvent {
  const TripPermissionRequested();
}

final class TripPermissionSettingsOpened extends TripRecordingActionEvent {
  const TripPermissionSettingsOpened();
}

/// Back from the settings: leave the permission screen if access is there now.
final class TripPermissionRechecked extends TripRecordingActionEvent {
  const TripPermissionRechecked();
}

final class TripEndRequested extends TripRecordingActionEvent {
  const TripEndRequested();
}

final class TripResumeRequested extends TripRecordingActionEvent {
  const TripResumeRequested();
}

final class TripDiscardRequested extends TripRecordingActionEvent {
  const TripDiscardRequested();
}
