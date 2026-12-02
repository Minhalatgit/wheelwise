import '../../domain/entities/faq.dart';

/// A row of the `faqs` table.
final class FaqModel {
  const FaqModel({
    required this.id,
    required this.question,
    required this.answer,
    required this.sortOrder,
  });

  factory FaqModel.fromJson(Map<String, dynamic> json) => FaqModel(
    id: json['id'] as String,
    question: json['question'] as String,
    answer: json['answer'] as String,
    sortOrder: (json['sort_order'] as num).toInt(),
  );

  final String id;
  final String question;
  final String answer;
  final int sortOrder;

  Map<String, dynamic> toJson() => {
    'id': id,
    'question': question,
    'answer': answer,
    'sort_order': sortOrder,
  };

  Faq toEntity() => Faq(id: id, question: question, answer: answer);
}
