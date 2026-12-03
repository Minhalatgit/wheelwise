part of 'push_bloc.dart';

sealed class PushState extends Equatable {
  const PushState();

  @override
  List<Object?> get props => [];
}

final class PushIdle extends PushState {
  const PushIdle();
}

/// The user tapped a push; its screen should open.
final class PushOpened extends PushState {
  const PushOpened(this.message);

  final PushMessage message;

  @override
  List<Object?> get props => [message];
}

/// A push arrived while the app was on screen, where the system shows
/// nothing.
final class PushReceived extends PushState {
  const PushReceived(this.message);

  final PushMessage message;

  @override
  List<Object?> get props => [message];
}
