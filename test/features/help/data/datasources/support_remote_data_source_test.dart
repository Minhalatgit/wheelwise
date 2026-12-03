@Tags(['integration'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/help/data/datasources/support_remote_data_source.dart';
import 'package:wheelwise/features/help/data/models/new_support_ticket_model.dart';
import 'package:wheelwise/features/help/domain/entities/support_ticket.dart';
import 'package:wheelwise/features/help/domain/entities/support_topic.dart';

import '../../../../helpers/supabase_test_user.dart';

/// Requires `supabase start` and the variables described in
/// `test/helpers/supabase_test_user.dart`.
void main() {
  final skip = LocalSupabase.skipReason;
  final bytes = Uint8List.fromList(List.filled(16, 1));
  const bucket = 'support-attachments';

  Future<SupabaseClient> signedInUser() async {
    final client = await createSignedInTestUser();
    addTearDown(client.dispose);
    return client;
  }

  group('SupportRemoteDataSourceImpl', skip: skip, () {
    test('creates a ticket owned by the user', () async {
      final client = await signedInUser();
      final dataSource = SupportRemoteDataSourceImpl(client);

      final ticket = await dataSource.createTicket(
        const NewSupportTicketModel(
          topic: SupportTopic.fuelOrExpenses,
          message: 'Average looks wrong',
        ),
      );

      expect(ticket.id, isNotEmpty);
      expect(ticket.topic, SupportTopic.fuelOrExpenses);
      expect(ticket.message, 'Average looks wrong');
      expect(ticket.attachmentPath, isNull);
      final row = await client
          .from('support_tickets')
          .select('user_id')
          .eq('id', ticket.id)
          .single();
      expect(row['user_id'], client.auth.currentUser!.id);
    });

    test('accepts every topic', () async {
      final dataSource = SupportRemoteDataSourceImpl(await signedInUser());

      for (final topic in SupportTopic.values) {
        final ticket = await dataSource.createTicket(
          NewSupportTicketModel(topic: topic, message: 'Hi'),
        );
        expect(ticket.topic, topic);
      }
    });

    test('accepts a message of the maximum length', () async {
      final dataSource = SupportRemoteDataSourceImpl(await signedInUser());
      final message = '🚗' * SupportTicket.maxMessageLength;

      final ticket = await dataSource.createTicket(
        NewSupportTicketModel(topic: SupportTopic.other, message: message),
      );

      expect(ticket.message, message);
    });

    test('rejects a message over the limit with ServerException', () async {
      final dataSource = SupportRemoteDataSourceImpl(await signedInUser());

      await expectLater(
        dataSource.createTicket(
          NewSupportTicketModel(
            topic: SupportTopic.other,
            message: 'a' * (SupportTicket.maxMessageLength + 1),
          ),
        ),
        throwsA(isA<ServerException>()),
      );
    });

    test('rejects tickets when signed out', () async {
      final client = LocalSupabase.anonymousClient();
      addTearDown(client.dispose);

      await expectLater(
        SupportRemoteDataSourceImpl(client).createTicket(
          const NewSupportTicketModel(topic: SupportTopic.other, message: 'Hi'),
        ),
        throwsA(isA<PermissionException>()),
      );
    });

    test('uploads a screenshot into the user folder and links it', () async {
      final client = await signedInUser();
      final uid = client.auth.currentUser!.id;
      final dataSource = SupportRemoteDataSourceImpl(client);

      final path = await dataSource.uploadAttachment(
        bytes: bytes,
        mimeType: 'image/png',
      );
      final ticket = await dataSource.createTicket(
        NewSupportTicketModel(
          topic: SupportTopic.account,
          message: 'See screenshot',
          attachmentPath: path,
        ),
      );

      expect(path, startsWith('$uid/'));
      expect(path, endsWith('.png'));
      expect(ticket.attachmentPath, path);
      expect(
        await client.storage.from(bucket).download(path),
        orderedEquals(bytes),
      );
    });

    test('deletes an uploaded screenshot', () async {
      final client = await signedInUser();
      final dataSource = SupportRemoteDataSourceImpl(client);
      final path = await dataSource.uploadAttachment(
        bytes: bytes,
        mimeType: 'image/jpeg',
      );

      await dataSource.deleteAttachment(path);

      await expectLater(
        client.storage.from(bucket).download(path),
        throwsA(isA<StorageException>()),
      );
    });

    test('uploading when signed out throws AuthenticationException', () async {
      final client = LocalSupabase.anonymousClient();
      addTearDown(client.dispose);

      await expectLater(
        SupportRemoteDataSourceImpl(client)
            .uploadAttachment(bytes: bytes, mimeType: 'image/jpeg'),
        throwsA(isA<AuthenticationException>()),
      );
    });

    test('rejects file types the bucket does not allow', () async {
      final dataSource = SupportRemoteDataSourceImpl(await signedInUser());

      await expectLater(
        dataSource.uploadAttachment(bytes: bytes, mimeType: 'application/pdf'),
        throwsA(isA<AppException>()),
      );
    });

    group('RLS', () {
      test("users cannot read another user's tickets", () async {
        final owner = await signedInUser();
        final other = await signedInUser();
        final ticket = await SupportRemoteDataSourceImpl(owner).createTicket(
          const NewSupportTicketModel(
            topic: SupportTopic.other,
            message: 'Private',
          ),
        );

        expect(
          await other.from('support_tickets').select().eq('id', ticket.id),
          isEmpty,
        );
        expect(
          await owner.from('support_tickets').select().eq('id', ticket.id),
          hasLength(1),
        );
      });

      test("users cannot read another user's screenshots", () async {
        final owner = await signedInUser();
        final other = await signedInUser();
        final path = await SupportRemoteDataSourceImpl(owner)
            .uploadAttachment(bytes: bytes, mimeType: 'image/jpeg');

        await expectLater(
          other.storage.from(bucket).download(path),
          throwsA(isA<StorageException>()),
        );
        await expectLater(
          other.storage.from(bucket).createSignedUrl(path, 60),
          throwsA(isA<StorageException>()),
        );
      });

      test("users cannot delete another user's screenshots", () async {
        final owner = await signedInUser();
        final other = await signedInUser();
        final path = await SupportRemoteDataSourceImpl(owner)
            .uploadAttachment(bytes: bytes, mimeType: 'image/jpeg');

        // Storage reports success but removes nothing that RLS hides.
        await SupportRemoteDataSourceImpl(other).deleteAttachment(path);

        expect(
          await owner.storage.from(bucket).download(path),
          orderedEquals(bytes),
        );
      });

      test("tickets cannot be created for another user", () async {
        final owner = await signedInUser();
        final other = await signedInUser();

        await expectLater(
          other.from('support_tickets').insert({
            'user_id': owner.auth.currentUser!.id,
            'topic': 'other',
            'message': 'Impersonation',
          }),
          throwsA(
            isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
          ),
        );
      });
    });
  });
}
