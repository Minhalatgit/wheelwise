import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/support_ticket.dart';
import '../entities/support_topic.dart';
import '../repositories/support_repository.dart';

/// Sends a support message, with an optional screenshot.
///
/// The message is trimmed; an empty message or one longer than
/// [SupportTicket.maxMessageLength] code points (the database limit) fails
/// with [ValidationReason.invalidInput] without calling the backend.
class SubmitSupportTicket
    implements UseCase<SupportTicket, SubmitSupportTicketParams> {
  const SubmitSupportTicket(this._repository);

  final SupportRepository _repository;

  @override
  Future<Result<SupportTicket>> call(SubmitSupportTicketParams params) async {
    final message = params.message.trim();
    if (message.isEmpty ||
        message.runes.length > SupportTicket.maxMessageLength) {
      return const Err(ValidationFailure(ValidationReason.invalidInput));
    }
    return _repository.submitTicket(
      topic: params.topic,
      message: message,
      attachment: params.attachment,
    );
  }
}

final class SubmitSupportTicketParams extends Equatable {
  const SubmitSupportTicketParams({
    required this.topic,
    required this.message,
    this.attachment,
  });

  final SupportTopic topic;
  final String message;
  final PickedImage? attachment;

  @override
  List<Object?> get props => [topic, message, attachment];
}
