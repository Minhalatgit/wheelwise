import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/help/domain/entities/faq.dart';
import 'package:wheelwise/features/help/domain/usecases/get_faqs.dart';

import '../../../../helpers/mocks/help_mocks.dart';

void main() {
  late MockFaqRepository repository;
  late GetFaqs useCase;

  const faqs = [Faq(id: '1', question: 'Q', answer: 'A')];

  setUp(() {
    repository = MockFaqRepository();
    useCase = GetFaqs(repository);
  });

  test('returns the FAQs from the repository', () async {
    when(() => repository.getFaqs())
        .thenAnswer((_) async => const Success(faqs));

    expect(await useCase(const NoParams()), const Success(faqs));
    verify(() => repository.getFaqs()).called(1);
  });

  test('passes failures through', () async {
    when(() => repository.getFaqs())
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(
      await useCase(const NoParams()),
      const Err<List<Faq>>(NetworkFailure()),
    );
  });
}
