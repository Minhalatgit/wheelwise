import 'package:equatable/equatable.dart';

import 'notification_details.dart';
import 'notification_type.dart';

/// One entry of the notifications inbox.
final class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.type,
    required this.createdAt,
    this.details,
    this.readAt,
  });

  final String id;
  final NotificationType type;

  /// `null` when [type] has no data, or the data couldn't be read.
  final NotificationDetails? details;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  AppNotification markedRead(DateTime at) => AppNotification(
    id: id,
    type: type,
    details: details,
    createdAt: createdAt,
    readAt: readAt ?? at,
  );

  @override
  List<Object?> get props => [id, type, details, createdAt, readAt];
}
