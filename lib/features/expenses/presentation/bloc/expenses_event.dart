part of 'expenses_bloc.dart';

sealed class ExpensesEvent extends Equatable {
  const ExpensesEvent();

  @override
  List<Object?> get props => [];
}

/// Events that (re)subscribe to the vehicle. They share one handler, so the
/// newest one wins.
sealed class ExpensesSubscriptionEvent extends ExpensesEvent {
  const ExpensesSubscriptionEvent();
}

/// First load, and Retry: (re)subscribes to the shown vehicle.
final class ExpensesRequested extends ExpensesSubscriptionEvent {
  const ExpensesRequested();
}

/// The user picked another vehicle to look at.
final class ExpensesVehicleSelected extends ExpensesSubscriptionEvent {
  const ExpensesVehicleSelected(this.vehicleId);

  final String vehicleId;

  @override
  List<Object?> get props => [vehicleId];
}

/// Events that load the shown month. They share one handler, so the newest
/// one wins.
sealed class ExpensesReloadEvent extends ExpensesEvent {
  const ExpensesReloadEvent();
}

/// Pull-to-refresh, and after the form saved or deleted something.
final class ExpensesRefreshed extends ExpensesReloadEvent {
  const ExpensesRefreshed();
}

final class ExpensesMonthChanged extends ExpensesReloadEvent {
  const ExpensesMonthChanged(this.month);

  final DateTime month;

  @override
  List<Object?> get props => [month];
}

/// The vehicle stream produced a value.
final class _ExpensesVehicleReceived extends ExpensesReloadEvent {
  const _ExpensesVehicleReceived(this.result);

  final Result<VehicleSelection> result;

  // Never equal: a repeated failure must still be handled.
  @override
  List<Object?> get props => [identityHashCode(this)];
}
