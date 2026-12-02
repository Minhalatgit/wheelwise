import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/help/data/models/support_ticket_model.dart';
import 'package:wheelwise/features/help/domain/entities/support_ticket.dart';
import 'package:wheelwise/features/help/domain/entities/support_topic.dart';

void main() {
  final json = jsonDecode(
    File('test/fixtures/support_ticket.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final createdAt = DateTime.utc(2026, 12, 3, 10, 15, 30, 123);

  test('fromJson reads every column, with created_at in UTC', () {
    final model = SupportTicketModel.fromJson(json);

    expect(model.id, '7a1b2c3d-4e5f-4061-8293-a4b5c6d7e8f9');
    expect(model.topic, SupportTopic.fuelOrExpenses);
    expect(model.message, 'My fuel average looks wrong.');
    expect(
      model.attachmentPath,
      '11111111-2222-3333-4444-555555555555/1764720000000.jpg',
    );
    expect(model.createdAt, createdAt);
    expect(model.createdAt.isUtc, isTrue);
  });

  test('fromJson accepts a missing attachment', () {
    final model = SupportTicketModel.fromJson({
      ...json,
      'attachment_path': null,
    });

    expect(model.attachmentPath, isNull);
  });

  test('toJson writes the same values', () {
    final out = SupportTicketModel.fromJson(json).toJson();

    expect(out['id'], json['id']);
    expect(out['topic'], 'fuel_or_expenses');
    expect(out['message'], json['message']);
    expect(out['attachment_path'], json['attachment_path']);
    expect(DateTime.parse(out['created_at'] as String), createdAt);
  });

  test('toEntity', () {
    expect(
      SupportTicketModel.fromJson(json).toEntity(),
      SupportTicket(
        id: '7a1b2c3d-4e5f-4061-8293-a4b5c6d7e8f9',
        topic: SupportTopic.fuelOrExpenses,
        message: 'My fuel average looks wrong.',
        attachmentPath:
            '11111111-2222-3333-4444-555555555555/1764720000000.jpg',
        createdAt: createdAt,
      ),
    );
  });
}
