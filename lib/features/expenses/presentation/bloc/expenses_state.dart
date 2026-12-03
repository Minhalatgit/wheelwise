part of 'expenses_bloc.dart';

sealed class ExpensesState extends Equatable {
  const ExpensesState(this.month);

  /// The first day of the month shown by the month switcher.
  final DateTime month;

  @override
  List<Object?> get props => [month];
}

final class ExpensesInitial extends ExpensesState {
  const ExpensesInitial(super.month);
}

final class ExpensesLoadInProgress extends ExpensesState {
  const ExpensesLoadInProgress(super.month, {this.vehicle});

  final Vehicle? vehicle;

  @override
  List<Object?> get props => [month, vehicle];
}

/// The user has no vehicles yet.
final class ExpensesNoVehicle extends ExpensesState {
  const ExpensesNoVehicle(super.month);
}

final class ExpensesLoadFailure extends ExpensesState {
  const ExpensesLoadFailure(super.month, this.failure, {this.vehicle});

  final Failure failure;
  final Vehicle? vehicle;

  @override
  List<Object?> get props => [month, failure, vehicle];
}

/// A state with a month's expenses on screen.
sealed class ExpensesLoaded extends ExpensesState {
  ExpensesLoaded(this.vehicle, this.summary) : super(summary.month);

  final Vehicle vehicle;
  final ExpenseMonthSummary summary;

  @override
  List<Object?> get props => [vehicle, summary];
}

final class ExpensesLoadSuccess extends ExpensesLoaded {
  ExpensesLoadSuccess(super.vehicle, super.summary);
}

/// Reloading failed; the shown data stays and a snackbar shows [failure].
final class ExpensesRefreshFailure extends ExpensesLoaded {
  ExpensesRefreshFailure(super.vehicle, super.summary, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [vehicle, summary, failure];
}
