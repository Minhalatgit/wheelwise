import 'package:equatable/equatable.dart';

import 'support_topic.dart';

/// A message the user sent to support.
final class SupportTicket extends Equatable {
  const SupportTicket({
    required this.id,
    required this.topic,
    required this.message,
    required this.createdAt,
    this.attachmentPath,
  });

  /// The longest message the backend accepts, in Unicode code points.
  static const int maxMessageLength = 2000;

  final String id;
  final SupportTopic topic;
  final String message;

  /// Storage path of the attached screenshot, if any. Never a URL.
  final String? attachmentPath;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, topic, message, attachmentPath, createdAt];
}
