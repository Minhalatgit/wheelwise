import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/help/domain/entities/faq.dart';
import 'package:wheelwise/features/help/domain/usecases/search_faqs.dart';
import 'package:wheelwise/features/help/presentation/bloc/faqs_bloc.dart';

import '../../../../helpers/mocks/help_mocks.dart';

void main() {
  late MockGetFaqs getFaqs;
  late MockSearchFaqs searchFaqs;

  const vehicle = Faq(id: '1', question: 'Add a vehicle?', answer: 'Garage.');
  const fuel = Faq(id: '2', question: 'Fuel average?', answer: 'Full tanks.');
  const faqs = [vehicle, fuel];
  const loaded = FaqsLoadSuccess(faqs: faqs, query: '', results: faqs);

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const SearchFaqsParams(faqs: [], query: ''));
  });

  setUp(() {
    getFaqs = MockGetFaqs();
    searchFaqs = MockSearchFaqs();
    // Behaves like the real use case for the queries used below.
    when(() => searchFaqs(any())).thenAnswer((invocation) async {
      final params = invocation.positionalArguments.single as SearchFaqsParams;
      final query = params.query.toLowerCase();
      return Success(
        params.faqs
            .where((f) => f.question.toLowerCase().contains(query))
            .toList(),
      );
    });
  });

  FaqsBloc buildBloc({Duration debounce = Duration.zero}) => FaqsBloc(
    getFaqs: getFaqs,
    searchFaqs: searchFaqs,
    searchDebounce: debounce,
  );

  test('initial state is FaqsInitial', () {
    expect(buildBloc().state, const FaqsInitial());
  });

  group('FaqsRequested', () {
    blocTest<FaqsBloc, FaqsState>(
      'emits in progress, then every FAQ',
      setUp: () =>
          when(() => getFaqs(any()))
              .thenAnswer((_) async => const Success(faqs)),
      build: buildBloc,
      act: (bloc) => bloc.add(const FaqsRequested()),
      expect: () => const [FaqsLoadInProgress(), loaded],
    );

    blocTest<FaqsBloc, FaqsState>(
      'emits in progress, then the failure',
      setUp: () =>
          when(() => getFaqs(any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: buildBloc,
      act: (bloc) => bloc.add(const FaqsRequested()),
      expect: () => const [
        FaqsLoadInProgress(),
        FaqsLoadFailure(NetworkFailure()),
      ],
    );

    blocTest<FaqsBloc, FaqsState>(
      'Retry after a failure loads again',
      setUp: () =>
          when(() => getFaqs(any()))
              .thenAnswer((_) async => const Success(faqs)),
      build: buildBloc,
      seed: () => const FaqsLoadFailure(NetworkFailure()),
      act: (bloc) => bloc.add(const FaqsRequested()),
      expect: () => const [FaqsLoadInProgress(), loaded],
    );
  });

  group('FaqsRefreshed', () {
    blocTest<FaqsBloc, FaqsState>(
      'replaces the list without a loading state, keeping the search',
      setUp: () =>
          when(() => getFaqs(any()))
              .thenAnswer((_) async => const Success([fuel])),
      build: buildBloc,
      seed: () =>
          const FaqsLoadSuccess(faqs: faqs, query: 'fuel', results: [fuel]),
      act: (bloc) => bloc.add(const FaqsRefreshed()),
      expect: () => const [
        FaqsLoadSuccess(faqs: [fuel], query: 'fuel', results: [fuel]),
      ],
    );

    blocTest<FaqsBloc, FaqsState>(
      'keeps the current list and reports the failure',
      setUp: () =>
          when(() => getFaqs(any()))
              .thenAnswer((_) async => const Err(ServerFailure())),
      build: buildBloc,
      seed: () => loaded,
      act: (bloc) => bloc.add(const FaqsRefreshed()),
      expect: () => const [
        FaqsRefreshFailure(
          faqs: faqs,
          query: '',
          results: faqs,
          failure: ServerFailure(),
        ),
      ],
    );

    blocTest<FaqsBloc, FaqsState>(
      'loads from scratch when nothing is loaded yet',
      setUp: () =>
          when(() => getFaqs(any()))
              .thenAnswer((_) async => const Success(faqs)),
      build: buildBloc,
      act: (bloc) => bloc.add(const FaqsRefreshed()),
      expect: () => const [FaqsLoadInProgress(), loaded],
    );
  });

  group('FaqsSearchChanged', () {
    blocTest<FaqsBloc, FaqsState>(
      'shows the matching FAQs',
      build: buildBloc,
      seed: () => loaded,
      act: (bloc) => bloc.add(const FaqsSearchChanged('fuel')),
      expect: () => const [
        FaqsLoadSuccess(faqs: faqs, query: 'fuel', results: [fuel]),
      ],
      verify: (_) => verify(
        () => searchFaqs(const SearchFaqsParams(faqs: faqs, query: 'fuel')),
      ).called(1),
    );

    blocTest<FaqsBloc, FaqsState>(
      'shows an empty result when nothing matches',
      build: buildBloc,
      seed: () => loaded,
      act: (bloc) => bloc.add(const FaqsSearchChanged('insurance')),
      expect: () => const [
        FaqsLoadSuccess(faqs: faqs, query: 'insurance', results: []),
      ],
    );

    blocTest<FaqsBloc, FaqsState>(
      'clears a refresh failure',
      build: buildBloc,
      seed: () => const FaqsRefreshFailure(
        faqs: faqs,
        query: '',
        results: faqs,
        failure: ServerFailure(),
      ),
      act: (bloc) => bloc.add(const FaqsSearchChanged('add')),
      expect: () => const [
        FaqsLoadSuccess(faqs: faqs, query: 'add', results: [vehicle]),
      ],
    );

    blocTest<FaqsBloc, FaqsState>(
      'waits for typing to pause and searches only the last text',
      build: () => buildBloc(debounce: const Duration(milliseconds: 50)),
      seed: () => loaded,
      act: (bloc) async {
        bloc.add(const FaqsSearchChanged('f'));
        await Future<void>.delayed(const Duration(milliseconds: 10));
        bloc.add(const FaqsSearchChanged('fu'));
        await Future<void>.delayed(const Duration(milliseconds: 10));
        bloc.add(const FaqsSearchChanged('add'));
      },
      wait: const Duration(milliseconds: 100),
      expect: () => const [
        FaqsLoadSuccess(faqs: faqs, query: 'add', results: [vehicle]),
      ],
      verify: (_) => verify(() => searchFaqs(any())).called(1),
    );

    blocTest<FaqsBloc, FaqsState>(
      'is ignored before the FAQs are loaded',
      build: buildBloc,
      seed: () => const FaqsLoadInProgress(),
      act: (bloc) => bloc.add(const FaqsSearchChanged('fuel')),
      expect: () => const <FaqsState>[],
      verify: (_) => verifyNever(() => searchFaqs(any())),
    );

    blocTest<FaqsBloc, FaqsState>(
      'shows every FAQ if filtering ever fails',
      setUp: () =>
          when(() => searchFaqs(any()))
              .thenAnswer((_) async => const Err(UnexpectedFailure())),
      build: buildBloc,
      seed: () => loaded,
      act: (bloc) => bloc.add(const FaqsSearchChanged('fuel')),
      expect: () => const [
        FaqsLoadSuccess(faqs: faqs, query: 'fuel', results: faqs),
      ],
    );
  });
}
