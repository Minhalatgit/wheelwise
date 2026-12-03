import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/help/domain/entities/faq.dart';
import 'package:wheelwise/features/help/domain/usecases/search_faqs.dart';

void main() {
  const useCase = SearchFaqs();

  const vehicle = Faq(
    id: '1',
    question: 'How do I add a vehicle?',
    answer: 'Open the Garage tab.',
  );
  const fuel = Faq(
    id: '2',
    question: 'How is fuel average calculated?',
    answer: 'From two full-tank fill-ups.',
  );
  const faqs = [vehicle, fuel];

  Future<List<Faq>> search(String query) async {
    final result = await useCase(SearchFaqsParams(faqs: faqs, query: query));
    return (result as Success<List<Faq>>).data;
  }

  test('a blank query returns every FAQ in order', () async {
    expect(await search(''), faqs);
    expect(await search('   '), faqs);
  });

  test('matches the question, ignoring case', () async {
    expect(await search('VEHICLE'), [vehicle]);
  });

  test('matches the answer', () async {
    expect(await search('full-tank'), [fuel]);
  });

  test('every word must match, in any order', () async {
    expect(await search('average fuel'), [fuel]);
    expect(await search('fuel garage'), isEmpty);
  });

  test('returns an empty list when nothing matches', () async {
    expect(await search('insurance'), isEmpty);
  });
}
