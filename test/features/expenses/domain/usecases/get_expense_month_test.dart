import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_month_summary.dart';
import 'package:wheelwise/features/expenses/domain/usecases/get_expense_month.dart';

import '../../../../helpers/mocks/expenses_mocks.dart';
import '../../expense_test_data.dart';

void main() {
  late MockExpenseRepository repository;
  late GetExpenseMonth useCase;
  final params = GetExpenseMonthParams(vehicleId: 'v1', month: today);

  setUp(() {
    repository = MockExpenseRepository();
    useCase = GetExpenseMonth(repository);
  });

  void stub(Result<List<Never>> result) =>
      when(() => repository.getExpenses(vehicleId: 'v1', month: december))
          .thenAnswer((_) async => result);

  test('summarizes the first-of-month query', () async {
    when(() => repository.getExpenses(vehicleId: 'v1', month: december))
        .thenAnswer((_) async => Success([carWash, service]));

    final result = await useCase(params);

    expect((result as Success<ExpenseMonthSummary>).data, summary);
  });

  test('passes a failure on', () async {
    stub(const Err(NetworkFailure()));

    final result = await useCase(params);

    expect((result as Err).failure, const NetworkFailure());
  });
}
