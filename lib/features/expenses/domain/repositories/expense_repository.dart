import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/result/result.dart';
import '../entities/expense.dart';
import '../entities/expense_details.dart';

abstract interface class ExpenseRepository {
  /// The vehicle's expenses dated in [month], newest first.
  Future<Result<List<Expense>>> getExpenses({
    required String vehicleId,
    required DateTime month,
  });

  /// One expense, with a signed receipt URL when it has a receipt.
  Future<Result<Expense>> getExpense(String id);

  Future<Result<Expense>> addExpense(
    ExpenseDetails details, {
    PickedImage? receipt,
  });

  /// [newReceipt] replaces the stored photo; [removeReceipt] drops it.
  Future<Result<Expense>> updateExpense({
    required Expense original,
    required ExpenseDetails details,
    PickedImage? newReceipt,
    bool removeReceipt = false,
  });

  /// Deletes the expense and its receipt photo.
  Future<Result<void>> deleteExpense(Expense expense);
}
