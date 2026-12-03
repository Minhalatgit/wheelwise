part of 'notifications_bloc.dart';

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();

  @override
  List<Object?> get props => [];
}

/// First load and Retry.
final class NotificationsRequested extends NotificationsEvent {
  const NotificationsRequested();
}

/// Pull to refresh.
final class NotificationsRefreshed extends NotificationsEvent {
  const NotificationsRefreshed();
}

/// A notification was tapped.
final class NotificationOpened extends NotificationsEvent {
  const NotificationOpened(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

/// "Mark all read" was tapped.
final class NotificationsAllMarkedRead extends NotificationsEvent {
  const NotificationsAllMarkedRead();
}
