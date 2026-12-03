import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense.dart';
import 'package:wheelwise/features/expenses/domain/usecases/get_expense.dart';

import '../../../../helpers/mocks/expenses_mocks.dart';
import '../../expense_test_data.dart';

void main() {
  late MockExpenseRepository repository;

  setUp(() => repository = MockExpenseRepository());

  test('GetExpense returns the repository result', () async {
    final expected = Success<Expense>(service);
    when(() => repository.getExpense('e2')).thenAnswer((_) async => expected);

    expect(
      await GetExpense(repository)(const GetExpenseParams('e2')),
      expected,
    );
  });
}
