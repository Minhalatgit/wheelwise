import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/help/data/models/support_topic_model.dart';
import 'package:wheelwise/features/help/domain/entities/support_topic.dart';

void main() {
  test('maps every topic to the database check value', () {
    expect(
      {for (final t in SupportTopic.values) t: SupportTopicModel.toJson(t)},
      {
        SupportTopic.tripTracking: 'trip_tracking',
        SupportTopic.fuelOrExpenses: 'fuel_or_expenses',
        SupportTopic.account: 'account',
        SupportTopic.other: 'other',
      },
    );
  });

  test('round-trips every topic', () {
    for (final topic in SupportTopic.values) {
      expect(
        SupportTopicModel.fromJson(SupportTopicModel.toJson(topic)),
        topic,
      );
    }
  });

  test('reads an unknown value as other', () {
    expect(SupportTopicModel.fromJson('billing'), SupportTopic.other);
  });
}
