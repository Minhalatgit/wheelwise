part of 'expenses_bloc.dart';

sealed class ExpensesEvent extends Equatable {
  const ExpensesEvent();

  @override
  List<Object?> get props => [];
}

/// First load, and Retry: (re)subscribes to the default vehicle.
final class ExpensesRequested extends ExpensesEvent {
  const ExpensesRequested();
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

/// The default vehicle stream produced a value.
final class _ExpensesVehicleReceived extends ExpensesReloadEvent {
  const _ExpensesVehicleReceived(this.result);

  final Result<Vehicle?> result;

  // Never equal: a repeated failure must still be handled.
  @override
  List<Object?> get props => [identityHashCode(this)];
}
