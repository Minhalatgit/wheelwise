import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_category.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_details.dart';
import 'package:wheelwise/features/expenses/domain/usecases/add_expense.dart';

import '../../../../helpers/mocks/expenses_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../expense_test_data.dart';

void main() {
  late MockExpenseRepository expenses;
  late MockVehicleRepository vehicles;
  late AddExpense useCase;

  ExpenseDetails build({int? odometerKm, double amount = 150}) =>
      ExpenseDetails(
        vehicleId: 'v1',
        category: ExpenseCategory.parking,
        amount: amount,
        date: DateTime(2026, 12, 1),
        odometerKm: odometerKm,
      );

  setUpAll(() => registerFallbackValue(details));

  setUp(() {
    expenses = MockExpenseRepository();
    vehicles = MockVehicleRepository();
    useCase = AddExpense(expenses, vehicles, now: () => today);
    when(() => expenses.addExpense(any(), receipt: any(named: 'receipt')))
        .thenAnswer((_) async => Success<Expense>(carWash));
    when(() => vehicles.getVehicle('v1'))
        .thenAnswer((_) async => Success(corolla));
  });

  test('saves normalized details with the receipt', () async {
    final result = await useCase(
      AddExpenseParams(
        details: ExpenseDetails(
          vehicleId: 'v1',
          category: ExpenseCategory.parking,
          amount: 150,
          date: DateTime(2026, 12, 1, 9),
          note: '  ',
        ),
        receipt: photo,
      ),
    );

    expect(result, isA<Success<Expense>>());
    verify(() => expenses.addExpense(details, receipt: photo)).called(1);
    verifyZeroInteractions(vehicles);
  });

  test('accepts a reading equal to or above the odometer', () async {
    for (final km in [corolla.odometerKm, corolla.odometerKm + 1]) {
      expect(
        await useCase(AddExpenseParams(details: build(odometerKm: km))),
        isA<Success<Expense>>(),
      );
    }
  });

  test('rejects a reading below the odometer', () async {
    final result = await useCase(
      AddExpenseParams(details: build(odometerKm: corolla.odometerKm - 1)),
    );

    expect(
      (result as Err).failure,
      ValidationFailure(
        ValidationReason.odometerBelowPrevious,
        limit: corolla.odometerKm,
      ),
    );
    verifyZeroInteractions(expenses);
  });

  test('reports a failure to read the vehicle', () async {
    when(() => vehicles.getVehicle('v1'))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    final result = await useCase(
      AddExpenseParams(details: build(odometerKm: 1)),
    );

    expect((result as Err).failure, const NetworkFailure());
    verifyZeroInteractions(expenses);
  });

  test('rejects invalid input without calling the backend', () async {
    final result = await useCase(AddExpenseParams(details: build(amount: 0)));

    expect(
      (result as Err).failure,
      const ValidationFailure(ValidationReason.invalidInput),
    );
    verifyZeroInteractions(expenses);
    verifyZeroInteractions(vehicles);
  });
}
