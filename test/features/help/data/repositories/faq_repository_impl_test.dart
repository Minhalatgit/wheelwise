import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/help/data/models/faq_model.dart';
import 'package:wheelwise/features/help/data/repositories/faq_repository_impl.dart';
import 'package:wheelwise/features/help/domain/entities/faq.dart';

import '../../../../helpers/mocks/help_mocks.dart';

void main() {
  late MockFaqRemoteDataSource remote;
  late FaqRepositoryImpl repository;

  setUp(() {
    remote = MockFaqRemoteDataSource();
    repository = FaqRepositoryImpl(remote);
  });

  test('returns the FAQs as entities, in order', () async {
    when(() => remote.getFaqs()).thenAnswer(
      (_) async => const [
        FaqModel(id: '1', question: 'Q1', answer: 'A1', sortOrder: 10),
        FaqModel(id: '2', question: 'Q2', answer: 'A2', sortOrder: 20),
      ],
    );

    expect(
      await repository.getFaqs(),
      const Success([
        Faq(id: '1', question: 'Q1', answer: 'A1'),
        Faq(id: '2', question: 'Q2', answer: 'A2'),
      ]),
    );
  });

  for (final (exception, failure) in <(AppException, Failure)>[
    (const ServerException('x'), const ServerFailure('x')),
    (const NetworkException('x'), const NetworkFailure('x')),
    (const PermissionException('x'), const PermissionFailure('x')),
  ]) {
    test('maps ${exception.runtimeType} to ${failure.runtimeType}', () async {
      when(() => remote.getFaqs()).thenThrow(exception);

      expect(await repository.getFaqs(), Err<List<Faq>>(failure));
    });
  }

  test('maps unknown exceptions to UnexpectedFailure', () async {
    when(() => remote.getFaqs()).thenThrow(const FormatException('bad'));

    final result = await repository.getFaqs();

    expect((result as Err<List<Faq>>).failure, isA<UnexpectedFailure>());
  });
}
