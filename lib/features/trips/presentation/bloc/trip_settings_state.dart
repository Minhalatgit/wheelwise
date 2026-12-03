part of 'trip_settings_bloc.dart';

sealed class TripSettingsState extends Equatable {
  const TripSettingsState();

  @override
  List<Object?> get props => [];
}

final class TripSettingsInitial extends TripSettingsState {
  const TripSettingsInitial();
}

final class TripSettingsLoadInProgress extends TripSettingsState {
  const TripSettingsLoadInProgress();
}

final class TripSettingsLoadFailure extends TripSettingsState {
  const TripSettingsLoadFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

sealed class TripSettingsLoaded extends TripSettingsState {
  const TripSettingsLoaded(this.vehicles, this.access);

  final List<Vehicle> vehicles;

  /// `null` when it couldn't be read.
  final LocationAccess? access;

  @override
  List<Object?> get props => [vehicles, access];
}

final class TripSettingsLoadSuccess extends TripSettingsLoaded {
  const TripSettingsLoadSuccess(super.vehicles, super.access);
}

final class TripSettingsActionFailure extends TripSettingsLoaded {
  const TripSettingsActionFailure(super.vehicles, super.access, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [vehicles, access, failure];
}
