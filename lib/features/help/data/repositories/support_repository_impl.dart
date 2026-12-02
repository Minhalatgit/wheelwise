import 'dart:developer';

import '../../../../core/error/repository_guard.dart';
import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/support_ticket.dart';
import '../../domain/entities/support_topic.dart';
import '../../domain/repositories/support_repository.dart';
import '../datasources/support_remote_data_source.dart';
import '../models/new_support_ticket_model.dart';

final class SupportRepositoryImpl implements SupportRepository {
  const SupportRepositoryImpl(this._remote);

  final SupportRemoteDataSource _remote;

  @override
  Future<Result<SupportTicket>> submitTicket({
    required SupportTopic topic,
    required String message,
    PickedImage? attachment,
  }) => guardResult(() async {
    final path = attachment == null
        ? null
        : await _remote.uploadAttachment(
            bytes: attachment.bytes,
            mimeType: attachment.mimeType,
          );

    try {
      final model = await _remote.createTicket(
        NewSupportTicketModel(
          topic: topic,
          message: message,
          attachmentPath: path,
        ),
      );
      return model.toEntity();
    } on Exception {
      if (path != null) await _deleteQuietly(path);
      rethrow;
    }
  });

  /// Best-effort cleanup of an orphaned upload; the original failure is the
  /// one reported.
  Future<void> _deleteQuietly(String path) async {
    try {
      await _remote.deleteAttachment(path);
    } on Exception catch (e, stackTrace) {
      log(
        'Could not delete orphaned support attachment',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }
}
