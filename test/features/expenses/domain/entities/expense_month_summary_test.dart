import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_category.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_group.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_month_summary.dart';

import '../../expense_test_data.dart';

void main() {
  Expense expense(ExpenseCategory category, double amount) => Expense(
    id: '$category$amount',
    vehicleId: 'v1',
    category: category,
    amount: amount,
    date: today,
    createdAt: createdAt,
  );

  test('totals every group in display order', () {
    final result = ExpenseMonthSummary.fromEntries(december, [
      expense(ExpenseCategory.other, 1),
      expense(ExpenseCategory.insurance, 2),
      expense(ExpenseCategory.tyres, 3),
      expense(ExpenseCategory.carWash, 4),
      expense(ExpenseCategory.toll, 5),
      expense(ExpenseCategory.parking, 6),
      expense(ExpenseCategory.repair, 7),
      expense(ExpenseCategory.service, 8),
    ]);

    expect(result.total, 36);
    expect(result.groupTotals.keys, ExpenseGroup.values);
    expect(result.groupTotals.values, [15, 11, 4, 6]);
  });

  test('adds decimals without drifting and leaves out empty groups', () {
    final result = ExpenseMonthSummary.fromEntries(december, [
      expense(ExpenseCategory.toll, 0.1),
      expense(ExpenseCategory.parking, 0.2),
    ]);

    expect(result.total, 0.3);
    expect(result.groupTotals, {ExpenseGroup.parkingAndTolls: 0.3});
  });

  test('an empty month is zero', () {
    expect(emptySummary.total, 0);
    expect(emptySummary.groupTotals, isEmpty);
  });
}
