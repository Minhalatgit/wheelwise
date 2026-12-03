part of 'expense_form_bloc.dart';

sealed class ExpenseFormState extends Equatable {
  const ExpenseFormState();

  @override
  List<Object?> get props => [];
}

final class ExpenseFormInitial extends ExpenseFormState {
  const ExpenseFormInitial();
}

final class ExpenseFormLoadInProgress extends ExpenseFormState {
  const ExpenseFormLoadInProgress();
}

final class ExpenseFormLoadFailure extends ExpenseFormState {
  const ExpenseFormLoadFailure({required this.failure, this.expenseId});

  final Failure failure;
  final String? expenseId;

  @override
  List<Object?> get props => [failure, expenseId];
}

/// Adding, but the user has no vehicles yet.
final class ExpenseFormNoVehicle extends ExpenseFormState {
  const ExpenseFormNoVehicle();
}

/// The form is on screen.
sealed class ExpenseFormLoaded extends ExpenseFormState {
  const ExpenseFormLoaded(this.data);

  final ExpenseFormData data;

  /// Whether save, delete and photo changes are accepted.
  bool get acceptsActions => switch (this) {
    ExpenseFormReady() || ExpenseFormActionFailure() => true,
    ExpenseFormSubmitInProgress() ||
    ExpenseFormSubmitSuccess() ||
    ExpenseFormDeleteSuccess() => false,
  };

  @override
  List<Object?> get props => [data];
}

final class ExpenseFormReady extends ExpenseFormLoaded {
  const ExpenseFormReady(super.data);
}

final class ExpenseFormSubmitInProgress extends ExpenseFormLoaded {
  const ExpenseFormSubmitInProgress(super.data);
}

final class ExpenseFormSubmitSuccess extends ExpenseFormLoaded {
  const ExpenseFormSubmitSuccess(super.data);
}

final class ExpenseFormDeleteSuccess extends ExpenseFormLoaded {
  const ExpenseFormDeleteSuccess(super.data);
}

/// Saving, deleting or picking a photo failed; the form keeps its values.
final class ExpenseFormActionFailure extends ExpenseFormLoaded {
  const ExpenseFormActionFailure(super.data, this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [data, failure];
}
