import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/supabase_guard.dart';
import '../models/new_support_ticket_model.dart';
import '../models/support_ticket_model.dart';

abstract interface class SupportRemoteDataSource {
  /// Uploads a screenshot to the signed-in user's folder in the
  /// `support-attachments` bucket and returns its storage path
  /// (`<uid>/<timestamp>.<ext>`).
  ///
  /// Throws an [AuthenticationException] when no user is signed in.
  Future<String> uploadAttachment({
    required Uint8List bytes,
    required String mimeType,
  });

  /// Removes a previously uploaded screenshot.
  Future<void> deleteAttachment(String path);

  /// Inserts a support ticket for the signed-in user and returns the row.
  Future<SupportTicketModel> createTicket(NewSupportTicketModel ticket);
}

final class SupportRemoteDataSourceImpl implements SupportRemoteDataSource {
  const SupportRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  static const _bucket = 'support-attachments';
  static const _table = 'support_tickets';

  @override
  Future<String> uploadAttachment({
    required Uint8List bytes,
    required String mimeType,
  }) => guardSupabase(() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw const AuthenticationException('Not signed in');

    final path =
        '$uid/${DateTime.now().millisecondsSinceEpoch}.'
        '${_extensionFor(mimeType)}';
    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType),
        );
    return path;
  });

  @override
  Future<void> deleteAttachment(String path) => guardSupabase(() async {
    await _client.storage.from(_bucket).remove([path]);
  });

  @override
  Future<SupportTicketModel> createTicket(NewSupportTicketModel ticket) =>
      guardSupabase(() async {
        final row = await _client
            .from(_table)
            .insert(ticket.toJson())
            .select()
            .single();
        return SupportTicketModel.fromJson(row);
      });

  static String _extensionFor(String mimeType) => switch (mimeType) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    'image/heic' => 'heic',
    _ => 'jpg',
  };
}
