part of 'notifications_bloc.dart';

sealed class NotificationsState extends Equatable {
  const NotificationsState();

  @override
  List<Object?> get props => [];
}

final class NotificationsInitial extends NotificationsState {
  const NotificationsInitial();
}

final class NotificationsLoadInProgress extends NotificationsState {
  const NotificationsLoadInProgress();
}

final class NotificationsLoadFailure extends NotificationsState {
  const NotificationsLoadFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// States with a list on screen.
sealed class NotificationsLoaded extends NotificationsState {
  const NotificationsLoaded(this.notifications);

  /// Newest first.
  final List<AppNotification> notifications;

  bool get hasUnread => notifications.any((n) => n.isUnread);

  @override
  List<Object?> get props => [notifications];
}

final class NotificationsLoadSuccess extends NotificationsLoaded {
  const NotificationsLoadSuccess(super.notifications);
}

/// A refresh or "mark read" failed; the list stays.
final class NotificationsActionFailure extends NotificationsLoaded {
  const NotificationsActionFailure(super.notifications, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [notifications, failure];
}
