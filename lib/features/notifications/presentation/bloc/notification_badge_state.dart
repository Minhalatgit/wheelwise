part of 'notification_badge_bloc.dart';

sealed class NotificationBadgeState extends Equatable {
  const NotificationBadgeState();

  int get unreadCount => 0;

  @override
  List<Object?> get props => [unreadCount];
}

final class NotificationBadgeInitial extends NotificationBadgeState {
  const NotificationBadgeInitial();
}

final class NotificationBadgeLoadSuccess extends NotificationBadgeState {
  const NotificationBadgeLoadSuccess(this.unreadCount);

  @override
  final int unreadCount;
}
