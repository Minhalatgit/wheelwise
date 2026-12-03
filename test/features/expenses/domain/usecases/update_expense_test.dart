import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_category.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_details.dart';
import 'package:wheelwise/features/expenses/domain/usecases/update_expense.dart';

import '../../../../helpers/mocks/expenses_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../expense_test_data.dart';

void main() {
  late MockExpenseRepository expenses;
  late MockVehicleRepository vehicles;
  late UpdateExpense useCase;

  ExpenseDetails build({int? odometerKm, double amount = 900}) =>
      ExpenseDetails(
        vehicleId: 'v1',
        category: ExpenseCategory.service,
        amount: amount,
        date: DateTime(2026, 12, 1),
        odometerKm: odometerKm,
      );

  Future<Result<Expense>> run(ExpenseDetails d) =>
      useCase(UpdateExpenseParams(original: service, details: d));

  setUpAll(() {
    registerFallbackValue(details);
    registerFallbackValue(service);
  });

  setUp(() {
    expenses = MockExpenseRepository();
    vehicles = MockVehicleRepository();
    useCase = UpdateExpense(expenses, vehicles, now: () => today);
    when(
      () => expenses.updateExpense(
        original: any(named: 'original'),
        details: any(named: 'details'),
        newReceipt: any(named: 'newReceipt'),
        removeReceipt: any(named: 'removeReceipt'),
      ),
    ).thenAnswer((_) async => Success(service));
    when(() => vehicles.getVehicle('v1'))
        .thenAnswer((_) async => Success(corolla));
  });

  test('saves the changes with the receipt choice', () async {
    await useCase(
      UpdateExpenseParams(
        original: service,
        details: build(),
        newReceipt: photo,
        removeReceipt: true,
      ),
    );

    verify(
      () => expenses.updateExpense(
        original: service,
        details: build(),
        newReceipt: photo,
        removeReceipt: true,
      ),
    ).called(1);
  });

  test('keeps an unchanged old reading without checking', () async {
    final result = await run(build(odometerKm: service.odometerKm));

    expect(result, isA<Success<Expense>>());
    verifyZeroInteractions(vehicles);
  });

  test('rejects a changed reading below the odometer', () async {
    final result = await run(build(odometerKm: 10));

    expect(
      (result as Err).failure,
      ValidationFailure(
        ValidationReason.odometerBelowPrevious,
        limit: corolla.odometerKm,
      ),
    );
    verifyZeroInteractions(expenses);
  });

  test('accepts a changed reading at the odometer', () async {
    expect(
      await run(build(odometerKm: corolla.odometerKm)),
      isA<Success<Expense>>(),
    );
  });

  test('reports a failure to read the vehicle', () async {
    when(() => vehicles.getVehicle('v1'))
        .thenAnswer((_) async => const Err(ServerFailure()));

    final result = await run(build(odometerKm: 1));

    expect((result as Err).failure, const ServerFailure());
  });

  test('rejects invalid input', () async {
    final result = await run(build(amount: -1));

    expect(
      (result as Err).failure,
      const ValidationFailure(ValidationReason.invalidInput),
    );
    verifyZeroInteractions(expenses);
  });
}
