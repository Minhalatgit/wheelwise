part of 'home_bloc.dart';

sealed class HomeState extends Equatable {
  const HomeState({this.firstName = ''});

  /// For the greeting; empty while unknown.
  final String firstName;

  @override
  List<Object?> get props => [firstName];
}

final class HomeInitial extends HomeState {
  const HomeInitial();
}

final class HomeLoadInProgress extends HomeState {
  const HomeLoadInProgress({super.firstName});
}

final class HomeLoadFailure extends HomeState {
  const HomeLoadFailure(this.failure, {super.firstName});

  final Failure failure;

  @override
  List<Object?> get props => [firstName, failure];
}

/// The user has no vehicle yet.
final class HomeNoVehicle extends HomeState {
  const HomeNoVehicle({super.firstName});
}

/// A state with the dashboard on screen.
sealed class HomeLoaded extends HomeState {
  const HomeLoaded({
    required this.vehicle,
    required this.dashboard,
    super.firstName,
  });

  /// The default vehicle.
  final Vehicle vehicle;
  final HomeDashboard dashboard;

  @override
  List<Object?> get props => [firstName, vehicle, dashboard];
}

final class HomeLoadSuccess extends HomeLoaded {
  const HomeLoadSuccess({
    required super.vehicle,
    required super.dashboard,
    super.firstName,
  });
}

/// Refreshing failed; the old data stays and a snackbar shows [failure].
final class HomeRefreshFailure extends HomeLoaded {
  const HomeRefreshFailure({
    required super.vehicle,
    required super.dashboard,
    required this.failure,
    super.firstName,
  });

  final Failure failure;

  @override
  List<Object?> get props => [firstName, vehicle, dashboard, failure];
}
