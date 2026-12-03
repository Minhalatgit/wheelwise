import 'package:equatable/equatable.dart';

import '../../../notifications/domain/entities/notification_type.dart';

/// A push message about one inbox notification.
final class PushMessage extends Equatable {
  const PushMessage({required this.type, this.notificationId});

  final NotificationType type;
  final String? notificationId;

  @override
  List<Object?> get props => [type, notificationId];
}
