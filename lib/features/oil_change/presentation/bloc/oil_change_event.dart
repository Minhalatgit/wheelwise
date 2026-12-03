part of 'oil_change_bloc.dart';

sealed class OilChangeEvent extends Equatable {
  const OilChangeEvent();

  @override
  List<Object?> get props => [];
}

/// First load, and Retry: (re)subscribes to the default vehicle.
final class OilChangeRequested extends OilChangeEvent {
  const OilChangeRequested();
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

  final Result<Vehicle?> result;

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
