import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../vehicles/domain/repositories/vehicle_repository.dart';
import '../entities/expense.dart';
import '../entities/expense_details.dart';
import '../repositories/expense_repository.dart';

/// Saves a new expense. A given odometer reading can't be lower than the
/// vehicle's current one.
class AddExpense implements UseCase<Expense, AddExpenseParams> {
  const AddExpense(this._expenses, this._vehicles, {this._now = DateTime.now});

  final ExpenseRepository _expenses;
  final VehicleRepository _vehicles;
  final DateTime Function() _now;

  @override
  Future<Result<Expense>> call(AddExpenseParams params) async {
    final details = params.details.normalized();
    if (!details.isValid(today: _now())) {
      return const Err(ValidationFailure(ValidationReason.invalidInput));
    }
    final km = details.odometerKm;
    if (km != null) {
      // TODO(decision): the rule also applies to back-dated expenses (the
      // odometer is optional, so it can be left empty). Owner to confirm.
      switch (await _vehicles.getVehicle(details.vehicleId)) {
        case Err(:final failure):
          return Err(failure);
        case Success(:final data) when km < data.odometerKm:
          return Err(
            ValidationFailure(
              ValidationReason.odometerBelowPrevious,
              limit: data.odometerKm,
            ),
          );
        case Success():
          break;
      }
    }
    return _expenses.addExpense(details, receipt: params.receipt);
  }
}

final class AddExpenseParams extends Equatable {
  const AddExpenseParams({required this.details, this.receipt});

  final ExpenseDetails details;
  final PickedImage? receipt;

  @override
  List<Object?> get props => [details, receipt];
}
