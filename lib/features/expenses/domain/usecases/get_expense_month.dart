import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/date_format.dart';
import '../entities/expense_month_summary.dart';
import '../repositories/expense_repository.dart';

/// A vehicle's expenses for one month, with the total and group totals.
class GetExpenseMonth
    implements UseCase<ExpenseMonthSummary, GetExpenseMonthParams> {
  const GetExpenseMonth(this._repository);

  final ExpenseRepository _repository;

  @override
  Future<Result<ExpenseMonthSummary>> call(GetExpenseMonthParams params) async {
    final month = DateOnly.monthOf(params.month);
    final result = await _repository.getExpenses(
      vehicleId: params.vehicleId,
      month: month,
    );
    return switch (result) {
      Success(:final data) => Success(
        ExpenseMonthSummary.fromEntries(month, data),
      ),
      Err(:final failure) => Err(failure),
    };
  }
}

final class GetExpenseMonthParams extends Equatable {
  const GetExpenseMonthParams({required this.vehicleId, required this.month});

  final String vehicleId;
  final DateTime month;

  @override
  List<Object?> get props => [vehicleId, month];
}
