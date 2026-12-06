part of 'home_bloc.dart';

sealed class HomeState extends Equatable {
  const HomeState({this.name = ''});

  /// For the greeting; empty while unknown.
  final String name;

  @override
  List<Object?> get props => [name];
}

final class HomeInitial extends HomeState {
  const HomeInitial();
}

final class HomeLoadInProgress extends HomeState {
  const HomeLoadInProgress({super.name});
}

final class HomeLoadFailure extends HomeState {
  const HomeLoadFailure(this.failure, {super.name});

  final Failure failure;

  @override
  List<Object?> get props => [name, failure];
}

/// The user has no vehicle yet.
final class HomeNoVehicle extends HomeState {
  const HomeNoVehicle({super.name});
}

/// A state with the dashboard on screen.
sealed class HomeLoaded extends HomeState {
  const HomeLoaded({
    required this.vehicle,
    required this.dashboard,
    super.name,
  });

  /// The default vehicle.
  final Vehicle vehicle;
  final HomeDashboard dashboard;

  @override
  List<Object?> get props => [name, vehicle, dashboard];
}

final class HomeLoadSuccess extends HomeLoaded {
  const HomeLoadSuccess({
    required super.vehicle,
    required super.dashboard,
    super.name,
  });
}

/// Refreshing failed; the old data stays and a snackbar shows [failure].
final class HomeRefreshFailure extends HomeLoaded {
  const HomeRefreshFailure({
    required super.vehicle,
    required super.dashboard,
    required this.failure,
    super.name,
  });

  final Failure failure;

  @override
  List<Object?> get props => [name, vehicle, dashboard, failure];
}
