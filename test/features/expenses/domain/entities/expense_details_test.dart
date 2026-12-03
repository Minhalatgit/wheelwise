import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_category.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_details.dart';

import '../../expense_test_data.dart';

void main() {
  ExpenseDetails build({
    double amount = 100,
    DateTime? date,
    int? odometerKm,
    String? note,
  }) => ExpenseDetails(
    vehicleId: 'v1',
    category: ExpenseCategory.other,
    amount: amount,
    date: date ?? today,
    odometerKm: odometerKm,
    note: note,
  );

  bool valid(ExpenseDetails d) => d.normalized().isValid(today: today);

  test('normalized rounds to paisa, drops the time and trims the note', () {
    final result = build(
      amount: 10.005001,
      date: DateTime(2026, 12, 3, 18, 30),
      note: '  wash  ',
    ).normalized();

    expect(result.amount, 10.01);
    expect(result.date, DateTime(2026, 12, 3));
    expect(result.note, 'wash');
  });

  test('a blank note becomes null', () {
    expect(build(note: '   ').normalized().note, isNull);
  });

  test('accepts the limits', () {
    expect(valid(build(amount: 0.01)), isTrue);
    expect(valid(build(amount: ExpenseDetails.maxAmount)), isTrue);
    expect(valid(build(odometerKm: 0)), isTrue);
    expect(valid(build(note: '🚗' * ExpenseDetails.maxNoteLength)), isTrue);
    expect(valid(build(date: ExpenseDetails.firstDate)), isTrue);
  });

  test('rejects values outside the limits', () {
    expect(valid(build(amount: 0)), isFalse);
    expect(valid(build(amount: 0.004)), isFalse);
    expect(valid(build(amount: -1)), isFalse);
    expect(valid(build(amount: double.nan)), isFalse);
    expect(valid(build(amount: double.infinity)), isFalse);
    expect(valid(build(amount: 10000000000)), isFalse);
    expect(valid(build(date: DateTime(2026, 12, 4))), isFalse);
    expect(valid(build(date: DateTime(1999, 12, 31))), isFalse);
    expect(valid(build(odometerKm: -1)), isFalse);
    expect(valid(build(odometerKm: 10000000)), isFalse);
    expect(
      valid(build(note: 'a' * (ExpenseDetails.maxNoteLength + 1))),
      isFalse,
    );
  });
}
