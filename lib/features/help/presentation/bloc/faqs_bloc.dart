import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/faq.dart';
import '../../domain/usecases/get_faqs.dart';
import '../../domain/usecases/search_faqs.dart';

part 'faqs_event.dart';
part 'faqs_state.dart';

/// The FAQs screen: loads every FAQ once, then filters on the device.
class FaqsBloc extends Bloc<FaqsEvent, FaqsState> {
  FaqsBloc({
    required this._getFaqs,
    required this._searchFaqs,
    this._searchDebounce = const Duration(milliseconds: 300),
  }) : super(const FaqsInitial()) {
    on<FaqsRequested>(_onRequested, transformer: droppable());
    on<FaqsRefreshed>(_onRefreshed, transformer: droppable());
    on<FaqsSearchChanged>(_onSearchChanged, transformer: restartable());
  }

  final GetFaqs _getFaqs;
  final SearchFaqs _searchFaqs;

  /// Wait after the last keystroke before filtering.
  final Duration _searchDebounce;

  Future<void> _onRequested(
    FaqsRequested event,
    Emitter<FaqsState> emit,
  ) async {
    emit(const FaqsLoadInProgress());
    final result = await _getFaqs(const NoParams());
    switch (result) {
      case Success(:final data):
        emit(FaqsLoadSuccess(faqs: data, query: '', results: data));
      case Err(:final failure):
        emit(FaqsLoadFailure(failure));
    }
  }

  /// Keeps the current list on screen; a failure keeps it and reports the
  /// error with [FaqsRefreshFailure].
  Future<void> _onRefreshed(
    FaqsRefreshed event,
    Emitter<FaqsState> emit,
  ) async {
    final current = state;
    if (current is! FaqsLoaded) {
      return _onRequested(const FaqsRequested(), emit);
    }

    final result = await _getFaqs(const NoParams());
    switch (result) {
      case Success(:final data):
        emit(await _filtered(data, current.query));
      case Err(:final failure):
        emit(
          FaqsRefreshFailure(
            faqs: current.faqs,
            query: current.query,
            results: current.results,
            failure: failure,
          ),
        );
    }
  }

  Future<void> _onSearchChanged(
    FaqsSearchChanged event,
    Emitter<FaqsState> emit,
  ) async {
    await Future<void>.delayed(_searchDebounce);
    final current = state;
    if (emit.isDone || current is! FaqsLoaded) return;
    emit(await _filtered(current.faqs, event.query));
  }

  Future<FaqsLoadSuccess> _filtered(List<Faq> faqs, String query) async {
    final result = await _searchFaqs(
      SearchFaqsParams(faqs: faqs, query: query),
    );
    final results = switch (result) {
      Success(:final data) => data,
      // Filtering can't fail; show everything rather than nothing.
      Err() => faqs,
    };
    return FaqsLoadSuccess(faqs: faqs, query: query, results: results);
  }
}
