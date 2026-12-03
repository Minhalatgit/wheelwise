import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/supabase_guard.dart';
import '../../../../core/utils/date_format.dart';
import '../models/expense_details_model.dart';
import '../models/expense_model.dart';

abstract interface class ExpenseRemoteDataSource {
  /// The vehicle's expenses dated in [month], newest first.
  Future<List<ExpenseModel>> getExpenses({
    required String vehicleId,
    required DateTime month,
  });

  /// Throws [NotFoundException] if there is no such expense for this user.
  Future<ExpenseModel> getExpense(String id);

  Future<ExpenseModel> addExpense(ExpenseDetailsModel expense);

  /// Throws [NotFoundException] if there is no such expense for this user.
  Future<ExpenseModel> updateExpense(String id, ExpenseDetailsModel expense);

  /// Throws [NotFoundException] if nothing was deleted.
  Future<void> deleteExpense(String id);

  /// Uploads a photo to `receipts/<uid>/<timestamp>.<ext>` and returns that
  /// storage path. Throws [AuthenticationException] when signed out.
  Future<String> uploadReceipt({
    required Uint8List bytes,
    required String mimeType,
  });

  Future<void> deleteReceipt(String path);

  /// A signed URL for showing the photo at [path], valid for one hour.
  Future<String> createReceiptUrl(String path);
}

final class ExpenseRemoteDataSourceImpl implements ExpenseRemoteDataSource {
  const ExpenseRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  static const _table = 'expenses';
  static const _bucket = 'receipts';
  static const _signedUrlSeconds = 3600;

  @override
  Future<List<ExpenseModel>> getExpenses({
    required String vehicleId,
    required DateTime month,
  }) => guardSupabase(() async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('vehicle_id', vehicleId)
        .gte('date', DateOnly.toIso(DateTime(month.year, month.month)))
        .lt('date', DateOnly.toIso(DateTime(month.year, month.month + 1)))
        .order('date', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(ExpenseModel.fromJson).toList();
  });

  @override
  Future<ExpenseModel> getExpense(String id) => guardSupabase(() async {
    final row = await _client.from(_table).select().eq('id', id).single();
    return ExpenseModel.fromJson(row);
  });

  @override
  Future<ExpenseModel> addExpense(ExpenseDetailsModel expense) =>
      guardSupabase(() async {
        final row = await _client
            .from(_table)
            .insert(expense.toJson())
            .select()
            .single();
        return ExpenseModel.fromJson(row);
      });

  @override
  Future<ExpenseModel> updateExpense(String id, ExpenseDetailsModel expense) =>
      guardSupabase(() async {
        final row = await _client
            .from(_table)
            .update(expense.toJson())
            .eq('id', id)
            .select()
            .single();
        return ExpenseModel.fromJson(row);
      });

  @override
  Future<void> deleteExpense(String id) => guardSupabase(() async {
    final rows = await _client.from(_table).delete().eq('id', id).select('id');
    if (rows.isEmpty) throw const NotFoundException('Expense not found');
  });

  @override
  Future<String> uploadReceipt({
    required Uint8List bytes,
    required String mimeType,
  }) => guardSupabase(() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw const AuthenticationException('Not signed in');

    final path =
        '$uid/${DateTime.now().millisecondsSinceEpoch}.'
        '${_extensionFor(mimeType)}';
    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType),
        );
    return path;
  });

  @override
  Future<void> deleteReceipt(String path) => guardSupabase(() async {
    await _client.storage.from(_bucket).remove([path]);
  });

  @override
  Future<String> createReceiptUrl(String path) => guardSupabase(
    () =>
        _client.storage.from(_bucket).createSignedUrl(path, _signedUrlSeconds),
  );

  static String _extensionFor(String mimeType) => switch (mimeType) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    'image/heic' => 'heic',
    _ => 'jpg',
  };
}
