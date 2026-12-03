part of 'home_bloc.dart';

sealed class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

/// First load, and Retry after a failed load.
final class HomeRequested extends HomeEvent {
  const HomeRequested();
}

/// Pull-to-refresh and coming back to Home: reloads while keeping the current
/// content on screen.
final class HomeRefreshed extends HomeEvent {
  const HomeRefreshed();
}
