import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/domain/entities/image_source_type.dart';
import 'package:wheelwise/core/media/domain/entities/picked_image.dart';
import 'package:wheelwise/core/media/domain/usecases/pick_image.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/help/domain/entities/support_ticket.dart';
import 'package:wheelwise/features/help/domain/entities/support_topic.dart';
import 'package:wheelwise/features/help/domain/usecases/submit_support_ticket.dart';
import 'package:wheelwise/features/help/presentation/bloc/support_form_bloc.dart';

import '../../../../helpers/mocks.dart';
import '../../../../helpers/mocks/help_mocks.dart';

void main() {
  late MockPickImage pickImage;
  late MockSubmitSupportTicket submitSupportTicket;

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
  const submitted = SupportFormSubmitted(
    topic: SupportTopic.account,
    message: 'Help',
  );

  setUpAll(() {
    registerFallbackValue(const PickImageParams(ImageSourceType.gallery));
    registerFallbackValue(
      const SubmitSupportTicketParams(topic: SupportTopic.other, message: ''),
    );
  });

  setUp(() {
    pickImage = MockPickImage();
    submitSupportTicket = MockSubmitSupportTicket();
  });

  SupportFormBloc buildBloc() => SupportFormBloc(
    pickImage: pickImage,
    submitSupportTicket: submitSupportTicket,
  );

  test('initial state is ready with no attachment', () {
    expect(buildBloc().state, const SupportFormReady());
  });

  group('SupportFormAttachmentPicked', () {
    blocTest<SupportFormBloc, SupportFormState>(
      'holds the picked screenshot',
      setUp: () =>
          when(() => pickImage(any())).thenAnswer((_) async => Success(image)),
      build: buildBloc,
      act: (bloc) =>
          bloc.add(const SupportFormAttachmentPicked(ImageSourceType.camera)),
      expect: () => [SupportFormReady(attachment: image)],
      verify: (_) =>
          verify(() => pickImage(const PickImageParams(ImageSourceType.camera)))
              .called(1),
    );

    blocTest<SupportFormBloc, SupportFormState>(
      'does nothing when the user cancels',
      setUp: () =>
          when(() => pickImage(any()))
              .thenAnswer((_) async => const Success<PickedImage?>(null)),
      build: buildBloc,
      seed: () => SupportFormReady(attachment: image),
      act: (bloc) =>
          bloc.add(const SupportFormAttachmentPicked(ImageSourceType.gallery)),
      expect: () => const <SupportFormState>[],
    );

    blocTest<SupportFormBloc, SupportFormState>(
      'reports a failure and keeps the current screenshot',
      setUp: () =>
          when(() => pickImage(any()))
              .thenAnswer((_) async => const Err(PermissionFailure())),
      build: buildBloc,
      seed: () => SupportFormReady(attachment: image),
      act: (bloc) =>
          bloc.add(const SupportFormAttachmentPicked(ImageSourceType.gallery)),
      expect: () => [
        SupportFormAttachmentFailure(
          attachment: image,
          failure: const PermissionFailure(),
        ),
      ],
    );
  });

  blocTest<SupportFormBloc, SupportFormState>(
    'SupportFormAttachmentRemoved clears the screenshot',
    build: buildBloc,
    seed: () => SupportFormReady(attachment: image),
    act: (bloc) => bloc.add(const SupportFormAttachmentRemoved()),
    expect: () => const [SupportFormReady()],
  );

  group('SupportFormSubmitted', () {
    blocTest<SupportFormBloc, SupportFormState>(
      'sends the message with the screenshot and succeeds',
      setUp: () =>
          when(() => submitSupportTicket(any()))
              .thenAnswer((_) async => Success(ticket)),
      build: buildBloc,
      seed: () => SupportFormReady(attachment: image),
      act: (bloc) => bloc.add(submitted),
      expect: () => [
        SupportFormSubmitInProgress(attachment: image),
        SupportFormSubmitSuccess(attachment: image),
      ],
      verify: (_) => verify(
        () => submitSupportTicket(
          SubmitSupportTicketParams(
            topic: SupportTopic.account,
            message: 'Help',
            attachment: image,
          ),
        ),
      ).called(1),
    );

    blocTest<SupportFormBloc, SupportFormState>(
      'sends without a screenshot when none is attached',
      setUp: () =>
          when(() => submitSupportTicket(any()))
              .thenAnswer((_) async => Success(ticket)),
      build: buildBloc,
      act: (bloc) => bloc.add(submitted),
      expect: () => const [
        SupportFormSubmitInProgress(),
        SupportFormSubmitSuccess(),
      ],
      verify: (_) => verify(
        () => submitSupportTicket(
          const SubmitSupportTicketParams(
            topic: SupportTopic.account,
            message: 'Help',
          ),
        ),
      ).called(1),
    );

    blocTest<SupportFormBloc, SupportFormState>(
      'reports a failure and keeps the screenshot',
      setUp: () =>
          when(() => submitSupportTicket(any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: buildBloc,
      seed: () => SupportFormReady(attachment: image),
      act: (bloc) => bloc.add(submitted),
      expect: () => [
        SupportFormSubmitInProgress(attachment: image),
        SupportFormSubmitFailure(
          attachment: image,
          failure: const NetworkFailure(),
        ),
      ],
    );

    blocTest<SupportFormBloc, SupportFormState>(
      'ignores a second tap while sending',
      setUp: () => when(() => submitSupportTicket(any())).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return Success(ticket);
      }),
      build: buildBloc,
      act: (bloc) => bloc
        ..add(submitted)
        ..add(submitted),
      wait: const Duration(milliseconds: 50),
      expect: () => const [
        SupportFormSubmitInProgress(),
        SupportFormSubmitSuccess(),
      ],
      verify: (_) => verify(() => submitSupportTicket(any())).called(1),
    );

    blocTest<SupportFormBloc, SupportFormState>(
      'does not send again after success',
      build: buildBloc,
      seed: () => const SupportFormSubmitSuccess(),
      act: (bloc) => bloc.add(submitted),
      expect: () => const <SupportFormState>[],
      verify: (_) => verifyNever(() => submitSupportTicket(any())),
    );
  });
}
