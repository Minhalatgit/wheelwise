import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/result/result.dart';
import '../entities/support_ticket.dart';
import '../entities/support_topic.dart';

abstract interface class SupportRepository {
  /// Sends a support message for the signed-in user. When [attachment] is
  /// given it is uploaded first; if saving the message then fails, the
  /// uploaded file is removed again.
  Future<Result<SupportTicket>> submitTicket({
    required SupportTopic topic,
    required String message,
    PickedImage? attachment,
  });
}
