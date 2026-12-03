import 'package:equatable/equatable.dart';

import 'expense_category.dart';

/// A saved expense of one vehicle (fuel excluded).
final class Expense extends Equatable {
  const Expense({
    required this.id,
    required this.vehicleId,
    required this.category,
    required this.amount,
    required this.date,
    required this.createdAt,
    this.odometerKm,
    this.note,
    this.receiptPath,
    this.receiptUrl,
  });

  final String id;
  final String vehicleId;
  final ExpenseCategory category;

  /// Rupees, with at most two decimals.
  final double amount;

  /// Local midnight.
  final DateTime date;
  final DateTime createdAt;
  final int? odometerKm;
  final String? note;

  /// Storage path of the receipt photo.
  final String? receiptPath;

  /// A temporary signed URL for showing the receipt. Only set when a single
  /// expense is loaded, and `null` if signing failed.
  final String? receiptUrl;

  @override
  List<Object?> get props => [
    id,
    vehicleId,
    category,
    amount,
    date,
    createdAt,
    odometerKm,
    note,
    receiptPath,
    receiptUrl,
  ];
}
