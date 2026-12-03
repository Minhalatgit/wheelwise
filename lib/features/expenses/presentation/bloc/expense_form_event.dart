part of 'expense_form_bloc.dart';

sealed class ExpenseFormEvent extends Equatable {
  const ExpenseFormEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the form: [expenseId] is `null` when adding.
final class ExpenseFormStarted extends ExpenseFormEvent {
  const ExpenseFormStarted({this.expenseId});

  final String? expenseId;

  @override
  List<Object?> get props => [expenseId];
}

final class ExpenseFormPhotoPicked extends ExpenseFormEvent {
  const ExpenseFormPhotoPicked(this.source);

  final ImageSourceType source;

  @override
  List<Object?> get props => [source];
}

final class ExpenseFormPhotoRemoved extends ExpenseFormEvent {
  const ExpenseFormPhotoRemoved();
}

final class ExpenseFormSubmitted extends ExpenseFormEvent {
  const ExpenseFormSubmitted({
    required this.category,
    required this.amount,
    required this.date,
    this.odometerKm,
    this.note,
  });

  final ExpenseCategory category;
  final double amount;
  final DateTime date;
  final int? odometerKm;
  final String? note;

  @override
  List<Object?> get props => [category, amount, date, odometerKm, note];
}

/// The user confirmed deleting the expense.
final class ExpenseFormDeleted extends ExpenseFormEvent {
  const ExpenseFormDeleted();
}
