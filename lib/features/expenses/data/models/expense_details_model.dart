import 'package:equatable/equatable.dart';

import '../../../../core/utils/date_format.dart';
import '../../domain/entities/expense_details.dart';
import 'expense_category_model.dart';

/// The insert / update payload. It never holds `id`, `user_id` or
/// `created_at`.
final class ExpenseDetailsModel extends Equatable {
  const ExpenseDetailsModel(
    this.details, {
    this.receiptPath,
    this.writeReceiptPath = false,
  });

  final ExpenseDetails details;
  final String? receiptPath;

  /// Whether `receipt_path` is part of the payload. `false` leaves the stored
  /// value alone; `true` with a `null` [receiptPath] clears it.
  final bool writeReceiptPath;

  Map<String, dynamic> toJson() => {
    'vehicle_id': details.vehicleId,
    'category': ExpenseCategoryModel.toJson(details.category),
    'amount': details.amount,
    'date': DateOnly.toIso(details.date),
    'odometer_km': details.odometerKm,
    'note': details.note,
    if (writeReceiptPath) 'receipt_path': receiptPath,
  };

  @override
  List<Object?> get props => [details, receiptPath, writeReceiptPath];
}
