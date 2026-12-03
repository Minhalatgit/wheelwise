import '../../domain/entities/expense_category.dart';

/// `expenses.category` text values.
abstract final class ExpenseCategoryModel {
  static ExpenseCategory fromJson(String value) => switch (value) {
    'service' => ExpenseCategory.service,
    'repair' => ExpenseCategory.repair,
    'car_wash' => ExpenseCategory.carWash,
    'parking' => ExpenseCategory.parking,
    'toll' => ExpenseCategory.toll,
    'insurance' => ExpenseCategory.insurance,
    'tyres' => ExpenseCategory.tyres,
    'other' => ExpenseCategory.other,
    _ => throw FormatException('Unknown expense category: $value'),
  };

  static String toJson(ExpenseCategory category) => switch (category) {
    ExpenseCategory.service => 'service',
    ExpenseCategory.repair => 'repair',
    ExpenseCategory.carWash => 'car_wash',
    ExpenseCategory.parking => 'parking',
    ExpenseCategory.toll => 'toll',
    ExpenseCategory.insurance => 'insurance',
    ExpenseCategory.tyres => 'tyres',
    ExpenseCategory.other => 'other',
  };
}
