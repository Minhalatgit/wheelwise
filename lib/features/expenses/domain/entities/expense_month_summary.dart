import 'package:equatable/equatable.dart';

import 'expense.dart';
import 'expense_group.dart';

/// One vehicle's expenses in one month.
final class ExpenseMonthSummary extends Equatable {
  const ExpenseMonthSummary({
    required this.month,
    required this.entries,
    required this.total,
    required this.groupTotals,
  });

  /// Adds up [entries] in whole paisa, so decimals don't drift.
  factory ExpenseMonthSummary.fromEntries(
    DateTime month,
    List<Expense> entries,
  ) {
    final paisa = <ExpenseGroup, int>{};
    var total = 0;
    for (final entry in entries) {
      final value = (entry.amount * 100).round();
      total += value;
      paisa.update(
        entry.category.group,
        (sum) => sum + value,
        ifAbsent: () => value,
      );
    }
    return ExpenseMonthSummary(
      month: month,
      entries: entries,
      total: total / 100,
      groupTotals: {
        for (final group in ExpenseGroup.values)
          if (paisa[group] case final sum?) group: sum / 100,
      },
    );
  }

  /// The first day of the month.
  final DateTime month;

  /// Newest first.
  final List<Expense> entries;
  final double total;

  /// Only the groups that have expenses, in [ExpenseGroup] order.
  final Map<ExpenseGroup, double> groupTotals;

  @override
  List<Object?> get props => [month, entries, total, groupTotals];
}
