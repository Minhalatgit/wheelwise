part of 'notification_badge_bloc.dart';

sealed class NotificationBadgeEvent extends Equatable {
  const NotificationBadgeEvent();

  @override
  List<Object?> get props => [];
}

/// First load and every later refresh.
final class NotificationBadgeRequested extends NotificationBadgeEvent {
  const NotificationBadgeRequested();
}
