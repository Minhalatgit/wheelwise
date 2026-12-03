import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/notifications/domain/entities/notification_type.dart';
import 'package:wheelwise/features/push/data/models/push_message_model.dart';
import 'package:wheelwise/features/push/domain/entities/push_message.dart';

void main() {
  final json = jsonDecode(
    File('test/fixtures/push_message.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('reads, writes and converts the fixture', () {
    final model = PushMessageModel.fromJson(json);

    expect(model.toJson(), json);
    expect(
      model.toEntity(),
      const PushMessage(
        type: NotificationType.oilChangeDue,
        notificationId: 'n1',
      ),
    );
  });

  test('maps every pushed type, and anything else to unknown', () {
    NotificationType type(String value) =>
        PushMessageModel.fromJson({'type': value}).toEntity().type;

    expect(type('monthly_summary'), NotificationType.monthlySummary);
    expect(type('fuel_average_improved'), NotificationType.fuelAverageImproved);
    expect(type('other'), NotificationType.unknown);
    expect(
      PushMessageModel.fromJson(const {}).toEntity(),
      const PushMessage(type: NotificationType.unknown),
    );
  });
}
