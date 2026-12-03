import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/expense.dart';
import '../repositories/expense_repository.dart';

class GetExpense implements UseCase<Expense, GetExpenseParams> {
  const GetExpense(this._repository);

  final ExpenseRepository _repository;

  @override
  Future<Result<Expense>> call(GetExpenseParams params) =>
      _repository.getExpense(params.id);
}

final class GetExpenseParams extends Equatable {
  const GetExpenseParams(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}
