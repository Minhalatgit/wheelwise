import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/expenses/domain/usecases/delete_expense.dart';

import '../../../../helpers/mocks/expenses_mocks.dart';
import '../../expense_test_data.dart';

void main() {
  late MockExpenseRepository repository;

  setUp(() => repository = MockExpenseRepository());

  test('DeleteExpense passes the expense and the failure', () async {
    const expected = Err<void>(ServerFailure());
    when(() => repository.deleteExpense(service))
        .thenAnswer((_) async => expected);

    expect(
      await DeleteExpense(repository)(DeleteExpenseParams(service)),
      expected,
    );
  });
}
