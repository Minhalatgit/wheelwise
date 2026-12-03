import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/domain/entities/picked_image.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/help/domain/entities/support_ticket.dart';
import 'package:wheelwise/features/help/domain/entities/support_topic.dart';
import 'package:wheelwise/features/help/domain/usecases/submit_support_ticket.dart';

import '../../../../helpers/mocks/help_mocks.dart';

void main() {
  late MockSupportRepository repository;
  late SubmitSupportTicket useCase;

  final image = PickedImage(
    bytes: Uint8List.fromList([1, 2, 3]),
    fileName: 'shot.jpg',
    mimeType: 'image/jpeg',
  );
  final ticket = SupportTicket(
    id: 't1',
    topic: SupportTopic.account,
    message: 'Help',
    createdAt: DateTime.utc(2026, 12, 3),
  );

  setUpAll(() => registerFallbackValue(SupportTopic.other));

  setUp(() {
    repository = MockSupportRepository();
    useCase = SubmitSupportTicket(repository);
  });

  void stubSubmit(Result<SupportTicket> result) => when(
    () => repository.submitTicket(
      topic: any(named: 'topic'),
      message: any(named: 'message'),
      attachment: any(named: 'attachment'),
    ),
  ).thenAnswer((_) async => result);

  test('sends the trimmed message and the attachment', () async {
    stubSubmit(Success(ticket));

    final result = await useCase(
      SubmitSupportTicketParams(
        topic: SupportTopic.account,
        message: '  Help  ',
        attachment: image,
      ),
    );

    expect(result, Success(ticket));
    verify(
      () => repository.submitTicket(
        topic: SupportTopic.account,
        message: 'Help',
        attachment: image,
      ),
    ).called(1);
  });

  test('passes repository failures through', () async {
    stubSubmit(const Err(ServerFailure()));

    expect(
      await useCase(
        const SubmitSupportTicketParams(
          topic: SupportTopic.other,
          message: 'Help',
        ),
      ),
      const Err<SupportTicket>(ServerFailure()),
    );
  });

  test('rejects a blank message without calling the repository', () async {
    final result = await useCase(
      const SubmitSupportTicketParams(topic: SupportTopic.other, message: ' '),
    );

    expect(
      result,
      const Err<SupportTicket>(
        ValidationFailure(ValidationReason.invalidInput),
      ),
    );
    verifyZeroInteractions(repository);
  });

  test('accepts a message of exactly the maximum length', () async {
    stubSubmit(Success(ticket));
    final message = 'a' * SupportTicket.maxMessageLength;

    await useCase(
      SubmitSupportTicketParams(topic: SupportTopic.other, message: message),
    );

    verify(
      () => repository.submitTicket(
        topic: SupportTopic.other,
        message: message,
        attachment: null,
      ),
    ).called(1);
  });

  test('rejects a message longer than the database allows', () async {
    final result = await useCase(
      SubmitSupportTicketParams(
        topic: SupportTopic.other,
        message: 'a' * (SupportTicket.maxMessageLength + 1),
      ),
    );

    expect(
      result,
      const Err<SupportTicket>(
        ValidationFailure(ValidationReason.invalidInput),
      ),
    );
    verifyZeroInteractions(repository);
  });

  test('counts code points like Postgres, not UTF-16 units', () async {
    stubSubmit(Success(ticket));
    // Each emoji is one code point but two UTF-16 units.
    final message = '🚗' * SupportTicket.maxMessageLength;

    final result = await useCase(
      SubmitSupportTicketParams(topic: SupportTopic.other, message: message),
    );

    expect(result, Success(ticket));
  });
}
