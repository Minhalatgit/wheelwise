import 'package:equatable/equatable.dart';

import '../../../notifications/domain/entities/notification_type.dart';
import '../../domain/entities/push_message.dart';

/// The `data` block the `send-push` Edge Function attaches to a message.
final class PushMessageModel extends Equatable {
  const PushMessageModel({required this.type, this.notificationId});

  factory PushMessageModel.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    final id = json['notification_id'];
    return PushMessageModel(
      type: type is String ? type : '',
      notificationId: id is String && id.isNotEmpty ? id : null,
    );
  }

  final String type;
  final String? notificationId;

  Map<String, dynamic> toJson() => {
    'type': type,
    'notification_id': notificationId,
  };

  PushMessage toEntity() => PushMessage(
    type: switch (type) {
      'oil_change_due' => NotificationType.oilChangeDue,
      'monthly_summary' => NotificationType.monthlySummary,
      'fuel_average_improved' => NotificationType.fuelAverageImproved,
      _ => NotificationType.unknown,
    },
    notificationId: notificationId,
  );

  @override
  List<Object?> get props => [type, notificationId];
}
