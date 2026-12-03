import 'dart:developer';

import '../../../../core/error/repository_guard.dart';
import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/expense.dart';
import '../../domain/entities/expense_details.dart';
import '../../domain/repositories/expense_repository.dart';
import '../datasources/expense_remote_data_source.dart';
import '../models/expense_details_model.dart';
import '../models/expense_model.dart';

final class ExpenseRepositoryImpl implements ExpenseRepository {
  const ExpenseRepositoryImpl(this._remote);

  final ExpenseRemoteDataSource _remote;

  @override
  Future<Result<List<Expense>>> getExpenses({
    required String vehicleId,
    required DateTime month,
  }) => guardResult(() async {
    final models = await _remote.getExpenses(
      vehicleId: vehicleId,
      month: month,
    );
    return [for (final model in models) model.toEntity()];
  });

  @override
  Future<Result<Expense>> getExpense(String id) => guardResult(() async {
    final model = await _remote.getExpense(id);
    final path = model.receiptPath;
    String? url;
    if (path != null) {
      // The expense is still usable without a preview of its receipt.
      try {
        url = await _remote.createReceiptUrl(path);
      } on Exception catch (e, stackTrace) {
        log('Could not sign receipt URL', error: e, stackTrace: stackTrace);
      }
    }
    return model.toEntity(receiptUrl: url);
  });

  @override
  Future<Result<Expense>> addExpense(
    ExpenseDetails details, {
    PickedImage? receipt,
  }) => guardResult(() async {
    final path = await _upload(receipt);
    final model = await _saveOrDiscard(
      path,
      () => _remote.addExpense(
        ExpenseDetailsModel(
          details,
          receiptPath: path,
          writeReceiptPath: path != null,
        ),
      ),
    );
    return model.toEntity();
  });

  @override
  Future<Result<Expense>> updateExpense({
    required Expense original,
    required ExpenseDetails details,
    PickedImage? newReceipt,
    bool removeReceipt = false,
  }) => guardResult(() async {
    final path = await _upload(newReceipt);
    final changesReceipt = path != null || removeReceipt;
    final model = await _saveOrDiscard(
      path,
      () => _remote.updateExpense(
        original.id,
        ExpenseDetailsModel(
          details,
          receiptPath: path,
          writeReceiptPath: changesReceipt,
        ),
      ),
    );
    // Only after the row no longer points at the old photo.
    final old = original.receiptPath;
    if (changesReceipt && old != null) await _deleteQuietly(old);
    return model.toEntity();
  });

  @override
  Future<Result<void>> deleteExpense(Expense expense) => guardResult(() async {
    await _remote.deleteExpense(expense.id);
    final path = expense.receiptPath;
    if (path != null) await _deleteQuietly(path);
  });

  Future<String?> _upload(PickedImage? receipt) async => receipt == null
      ? null
      : await _remote.uploadReceipt(
          bytes: receipt.bytes,
          mimeType: receipt.mimeType,
        );

  /// Runs [save]; if it fails, removes the photo just uploaded to [path].
  Future<ExpenseModel> _saveOrDiscard(
    String? path,
    Future<ExpenseModel> Function() save,
  ) async {
    try {
      return await save();
    } on Exception {
      if (path != null) await _deleteQuietly(path);
      rethrow;
    }
  }

  /// Best-effort removal of a photo nothing points at any more.
  Future<void> _deleteQuietly(String path) async {
    try {
      await _remote.deleteReceipt(path);
    } on Exception catch (e, stackTrace) {
      log('Could not delete receipt', error: e, stackTrace: stackTrace);
    }
  }
}
