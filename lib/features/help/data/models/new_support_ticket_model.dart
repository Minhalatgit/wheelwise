import '../../domain/entities/support_topic.dart';
import 'support_topic_model.dart';

/// The insert payload for `support_tickets`. `id`, `user_id` and
/// `created_at` are column defaults, so they are never sent.
final class NewSupportTicketModel {
  const NewSupportTicketModel({
    required this.topic,
    required this.message,
    this.attachmentPath,
  });

  factory NewSupportTicketModel.fromJson(Map<String, dynamic> json) =>
      NewSupportTicketModel(
        topic: SupportTopicModel.fromJson(json['topic'] as String),
        message: json['message'] as String,
        attachmentPath: json['attachment_path'] as String?,
      );

  final SupportTopic topic;
  final String message;
  final String? attachmentPath;

  Map<String, dynamic> toJson() => {
    'topic': SupportTopicModel.toJson(topic),
    'message': message,
    'attachment_path': attachmentPath,
  };
}
