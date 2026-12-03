part of 'faqs_bloc.dart';

sealed class FaqsState extends Equatable {
  const FaqsState();

  @override
  List<Object?> get props => [];
}

final class FaqsInitial extends FaqsState {
  const FaqsInitial();
}

final class FaqsLoadInProgress extends FaqsState {
  const FaqsLoadInProgress();
}

final class FaqsLoadFailure extends FaqsState {
  const FaqsLoadFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// A state with FAQs on screen.
sealed class FaqsLoaded extends FaqsState {
  const FaqsLoaded({
    required this.faqs,
    required this.query,
    required this.results,
  });

  /// Every FAQ.
  final List<Faq> faqs;

  /// The current search text.
  final String query;

  /// The FAQs matching [query].
  final List<Faq> results;

  @override
  List<Object?> get props => [faqs, query, results];
}

final class FaqsLoadSuccess extends FaqsLoaded {
  const FaqsLoadSuccess({
    required super.faqs,
    required super.query,
    required super.results,
  });
}

/// Pull-to-refresh failed; the previous FAQs stay on screen.
final class FaqsRefreshFailure extends FaqsLoaded {
  const FaqsRefreshFailure({
    required super.faqs,
    required super.query,
    required super.results,
    required this.failure,
  });

  final Failure failure;

  @override
  List<Object?> get props => [...super.props, failure];
}
