import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/expense.dart';
import '../repositories/expense_repository.dart';

class DeleteExpense implements UseCase<void, DeleteExpenseParams> {
  const DeleteExpense(this._repository);

  final ExpenseRepository _repository;

  @override
  Future<Result<void>> call(DeleteExpenseParams params) =>
      _repository.deleteExpense(params.expense);
}

final class DeleteExpenseParams extends Equatable {
  const DeleteExpenseParams(this.expense);

  final Expense expense;

  @override
  List<Object?> get props => [expense];
}
