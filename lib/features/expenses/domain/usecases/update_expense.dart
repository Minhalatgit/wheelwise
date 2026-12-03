import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../vehicles/domain/repositories/vehicle_repository.dart';
import '../entities/expense.dart';
import '../entities/expense_details.dart';
import '../repositories/expense_repository.dart';

/// Saves changes to an expense. A *changed* odometer reading can't be lower
/// than the vehicle's current one; an unchanged old reading stays valid.
class UpdateExpense implements UseCase<Expense, UpdateExpenseParams> {
  const UpdateExpense(
    this._expenses,
    this._vehicles, {
    this._now = DateTime.now,
  });

  final ExpenseRepository _expenses;
  final VehicleRepository _vehicles;
  final DateTime Function() _now;

  @override
  Future<Result<Expense>> call(UpdateExpenseParams params) async {
    final details = params.details.normalized();
    if (!details.isValid(today: _now())) {
      return const Err(ValidationFailure(ValidationReason.invalidInput));
    }
    final km = details.odometerKm;
    if (km != null && km != params.original.odometerKm) {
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
    return _expenses.updateExpense(
      original: params.original,
      details: details,
      newReceipt: params.newReceipt,
      removeReceipt: params.removeReceipt,
    );
  }
}

final class UpdateExpenseParams extends Equatable {
  const UpdateExpenseParams({
    required this.original,
    required this.details,
    this.newReceipt,
    this.removeReceipt = false,
  });

  final Expense original;
  final ExpenseDetails details;
  final PickedImage? newReceipt;
  final bool removeReceipt;

  @override
  List<Object?> get props => [original, details, newReceipt, removeReceipt];
}
