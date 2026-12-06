part of 'oil_change_bloc.dart';

sealed class OilChangeEvent extends Equatable {
  const OilChangeEvent();

  @override
  List<Object?> get props => [];
}

/// Events that (re)subscribe to the vehicle. They share one handler, so the
/// newest one wins.
sealed class OilChangeSubscriptionEvent extends OilChangeEvent {
  const OilChangeSubscriptionEvent();
}

/// First load, and Retry: (re)subscribes to the shown vehicle.
final class OilChangeRequested extends OilChangeSubscriptionEvent {
  const OilChangeRequested();
}

/// The user picked another vehicle to look at.
final class OilChangeVehicleSelected extends OilChangeSubscriptionEvent {
  const OilChangeVehicleSelected(this.vehicleId);

  final String vehicleId;

  @override
  List<Object?> get props => [vehicleId];
}

/// Events that load the screen; the newest one wins.
sealed class OilChangeReloadEvent extends OilChangeEvent {
  const OilChangeReloadEvent();
}

/// Pull-to-refresh, and after an oil change was logged.
final class OilChangeRefreshed extends OilChangeReloadEvent {
  const OilChangeRefreshed();
}

final class _OilChangeVehicleReceived extends OilChangeReloadEvent {
  const _OilChangeVehicleReceived(this.result);

  final Result<VehicleSelection> result;

  // Never equal: a repeated failure must still be handled.
  @override
  List<Object?> get props => [identityHashCode(this)];
}

/// Writes; further ones are ignored while one runs.
sealed class OilChangeActionEvent extends OilChangeEvent {
  const OilChangeActionEvent();
}

/// The user confirmed deleting a history entry.
final class OilChangeDeleted extends OilChangeActionEvent {
  const OilChangeDeleted(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

final class OilChangeKmReminderToggled extends OilChangeActionEvent {
  const OilChangeKmReminderToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class OilChangeTimeReminderToggled extends OilChangeActionEvent {
  const OilChangeTimeReminderToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}
