import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/help/data/models/new_support_ticket_model.dart';
import 'package:wheelwise/features/help/domain/entities/support_topic.dart';

void main() {
  final json = jsonDecode(
    File('test/fixtures/new_support_ticket.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('fromJson reads the insert payload', () {
    final model = NewSupportTicketModel.fromJson(json);

    expect(model.topic, SupportTopic.tripTracking);
    expect(model.message, 'Trips stop recording when the screen is locked.');
    expect(model.attachmentPath, isNull);
  });

  test('toJson round-trips the fixture', () {
    expect(NewSupportTicketModel.fromJson(json).toJson(), json);
  });

  test('toJson never sends id, user_id or created_at', () {
    final out = const NewSupportTicketModel(
      topic: SupportTopic.account,
      message: 'Hi',
      attachmentPath: 'uid/1.jpg',
    ).toJson();

    expect(out.keys, unorderedEquals(['topic', 'message', 'attachment_path']));
    expect(out['topic'], 'account');
    expect(out['attachment_path'], 'uid/1.jpg');
  });
}
