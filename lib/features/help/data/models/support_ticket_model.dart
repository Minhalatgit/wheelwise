import '../../domain/entities/support_ticket.dart';
import '../../domain/entities/support_topic.dart';
import 'support_topic_model.dart';

/// A row of the `support_tickets` table, as returned after an insert.
final class SupportTicketModel {
  const SupportTicketModel({
    required this.id,
    required this.topic,
    required this.message,
    required this.createdAt,
    this.attachmentPath,
  });

  factory SupportTicketModel.fromJson(Map<String, dynamic> json) =>
      SupportTicketModel(
        id: json['id'] as String,
        topic: SupportTopicModel.fromJson(json['topic'] as String),
        message: json['message'] as String,
        attachmentPath: json['attachment_path'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
      );

  final String id;
  final SupportTopic topic;
  final String message;
  final String? attachmentPath;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'topic': SupportTopicModel.toJson(topic),
    'message': message,
    'attachment_path': attachmentPath,
    'created_at': createdAt.toUtc().toIso8601String(),
  };

  SupportTicket toEntity() => SupportTicket(
    id: id,
    topic: topic,
    message: message,
    attachmentPath: attachmentPath,
    createdAt: createdAt,
  );
}
