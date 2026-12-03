part of 'trip_settings_bloc.dart';

sealed class TripSettingsEvent extends Equatable {
  const TripSettingsEvent();

  @override
  List<Object?> get props => [];
}

/// First load, and Retry.
final class TripSettingsRequested extends TripSettingsEvent {
  const TripSettingsRequested();
}

/// Back from the system settings.
final class TripSettingsAccessRefreshed extends TripSettingsEvent {
  const TripSettingsAccessRefreshed();
}

/// Ask for location access, or open the settings that can grant it.
final class TripSettingsLocationActionRequested extends TripSettingsEvent {
  const TripSettingsLocationActionRequested();
}

final class TripSettingsDefaultVehicleSelected extends TripSettingsEvent {
  const TripSettingsDefaultVehicleSelected(this.vehicleId);

  final String vehicleId;

  @override
  List<Object?> get props => [vehicleId];
}
