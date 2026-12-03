import '../../domain/entities/support_topic.dart';

/// Maps [SupportTopic] to the `support_tickets.topic` check values.
abstract final class SupportTopicModel {
  static String toJson(SupportTopic topic) => switch (topic) {
    SupportTopic.tripTracking => 'trip_tracking',
    SupportTopic.fuelOrExpenses => 'fuel_or_expenses',
    SupportTopic.account => 'account',
    SupportTopic.other => 'other',
  };

  /// Unknown values (e.g. a topic added later) become [SupportTopic.other].
  static SupportTopic fromJson(String value) => switch (value) {
    'trip_tracking' => SupportTopic.tripTracking,
    'fuel_or_expenses' => SupportTopic.fuelOrExpenses,
    'account' => SupportTopic.account,
    _ => SupportTopic.other,
  };
}
