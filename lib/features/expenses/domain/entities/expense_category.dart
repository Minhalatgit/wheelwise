import 'expense_group.dart';

/// What an expense was for. Fuel is tracked separately.
enum ExpenseCategory {
  service(ExpenseGroup.serviceAndRepair),
  repair(ExpenseGroup.serviceAndRepair),
  carWash(ExpenseGroup.carWash),
  parking(ExpenseGroup.parkingAndTolls),
  toll(ExpenseGroup.parkingAndTolls),
  insurance(ExpenseGroup.other),
  // TODO(decision): tyres count as "Other" because PLAN.md names the four
  // groups but not their members; the owner may prefer "Service & repair".
  tyres(ExpenseGroup.other),
  other(ExpenseGroup.other);

  const ExpenseCategory(this.group);

  final ExpenseGroup group;
}
