part of 'push_bloc.dart';

sealed class PushEvent extends Equatable {
  const PushEvent();

  @override
  List<Object?> get props => [];
}

/// A user is signed in.
final class PushStarted extends PushEvent {
  const PushStarted();
}

/// The user signed out.
final class PushStopped extends PushEvent {
  const PushStopped();
}
