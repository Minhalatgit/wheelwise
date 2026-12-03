part of 'faqs_bloc.dart';

sealed class FaqsEvent extends Equatable {
  const FaqsEvent();

  @override
  List<Object?> get props => [];
}

/// First load, and Retry after a failed load.
final class FaqsRequested extends FaqsEvent {
  const FaqsRequested();
}

/// Pull-to-refresh.
final class FaqsRefreshed extends FaqsEvent {
  const FaqsRefreshed();
}

/// The search box text changed.
final class FaqsSearchChanged extends FaqsEvent {
  const FaqsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}
