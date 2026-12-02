import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/domain/entities/picked_image.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/help/data/models/new_support_ticket_model.dart';
import 'package:wheelwise/features/help/data/models/support_ticket_model.dart';
import 'package:wheelwise/features/help/data/repositories/support_repository_impl.dart';
import 'package:wheelwise/features/help/domain/entities/support_ticket.dart';
import 'package:wheelwise/features/help/domain/entities/support_topic.dart';

import '../../../../helpers/mocks/help_mocks.dart';

void main() {
  late MockSupportRemoteDataSource remote;
  late SupportRepositoryImpl repository;

  const path = 'uid/1.png';
  final bytes = Uint8List.fromList([1, 2, 3]);
  final image = PickedImage(
    bytes: bytes,
    fileName: 'shot.png',
    mimeType: 'image/png',
  );
  final createdAt = DateTime.utc(2026, 12, 3);

  SupportTicketModel row({String? attachmentPath}) => SupportTicketModel(
    id: 't1',
    topic: SupportTopic.account,
    message: 'Help',
    attachmentPath: attachmentPath,
    createdAt: createdAt,
  );

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(
      const NewSupportTicketModel(topic: SupportTopic.other, message: ''),
    );
  });

  setUp(() {
    remote = MockSupportRemoteDataSource();
    repository = SupportRepositoryImpl(remote);
  });

  NewSupportTicketModel capturedTicket() =>
      verify(() => remote.createTicket(captureAny())).captured.single
          as NewSupportTicketModel;

  test('without an attachment inserts the ticket only', () async {
    when(() => remote.createTicket(any())).thenAnswer((_) async => row());

    final result = await repository.submitTicket(
      topic: SupportTopic.account,
      message: 'Help',
    );

    expect(
      result,
      Success(
        SupportTicket(
          id: 't1',
          topic: SupportTopic.account,
          message: 'Help',
          createdAt: createdAt,
        ),
      ),
    );
    final sent = capturedTicket();
    expect(sent.topic, SupportTopic.account);
    expect(sent.message, 'Help');
    expect(sent.attachmentPath, isNull);
    verifyNever(
      () => remote.uploadAttachment(
        bytes: any(named: 'bytes'),
        mimeType: any(named: 'mimeType'),
      ),
    );
  });

  test('uploads the attachment first and stores its path', () async {
    when(() => remote.uploadAttachment(bytes: bytes, mimeType: 'image/png'))
        .thenAnswer((_) async => path);
    when(() => remote.createTicket(any()))
        .thenAnswer((_) async => row(attachmentPath: path));

    final result = await repository.submitTicket(
      topic: SupportTopic.account,
      message: 'Help',
      attachment: image,
    );

    expect((result as Success<SupportTicket>).data.attachmentPath, path);
    expect(capturedTicket().attachmentPath, path);
  });

  test('a failed upload returns its failure and inserts nothing', () async {
    when(
      () => remote.uploadAttachment(
        bytes: any(named: 'bytes'),
        mimeType: any(named: 'mimeType'),
      ),
    ).thenThrow(const PermissionException('denied'));

    final result = await repository.submitTicket(
      topic: SupportTopic.account,
      message: 'Help',
      attachment: image,
    );

    expect(result, const Err<SupportTicket>(PermissionFailure('denied')));
    verifyNever(() => remote.createTicket(any()));
  });

  test('a failed insert deletes the uploaded attachment', () async {
    when(
      () => remote.uploadAttachment(
        bytes: any(named: 'bytes'),
        mimeType: any(named: 'mimeType'),
      ),
    ).thenAnswer((_) async => path);
    when(() => remote.createTicket(any()))
        .thenThrow(const NetworkException('offline'));
    when(() => remote.deleteAttachment(path)).thenAnswer((_) async {});

    final result = await repository.submitTicket(
      topic: SupportTopic.account,
      message: 'Help',
      attachment: image,
    );

    expect(result, const Err<SupportTicket>(NetworkFailure('offline')));
    verify(() => remote.deleteAttachment(path)).called(1);
  });

  test('reports the insert failure even if cleanup fails too', () async {
    when(
      () => remote.uploadAttachment(
        bytes: any(named: 'bytes'),
        mimeType: any(named: 'mimeType'),
      ),
    ).thenAnswer((_) async => path);
    when(() => remote.createTicket(any()))
        .thenThrow(const ServerException('check'));
    when(() => remote.deleteAttachment(path))
        .thenThrow(const NetworkException('offline'));

    final result = await repository.submitTicket(
      topic: SupportTopic.account,
      message: 'Help',
      attachment: image,
    );

    expect(result, const Err<SupportTicket>(ServerFailure('check')));
  });

  for (final (exception, failure) in <(AppException, Failure)>[
    (const ServerException('x'), const ServerFailure('x')),
    (const NetworkException('x'), const NetworkFailure('x')),
    (const AuthenticationException('x'), const AuthenticationFailure('x')),
    (const PermissionException('x'), const PermissionFailure('x')),
  ]) {
    test('maps ${exception.runtimeType} to ${failure.runtimeType}', () async {
      when(() => remote.createTicket(any())).thenThrow(exception);

      expect(
        await repository.submitTicket(
          topic: SupportTopic.other,
          message: 'Help',
        ),
        Err<SupportTicket>(failure),
      );
      verifyNever(() => remote.deleteAttachment(any()));
    });
  }
}
