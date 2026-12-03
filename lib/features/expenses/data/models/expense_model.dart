import '../../../../core/utils/date_format.dart';
import '../../domain/entities/expense.dart';
import '../../domain/entities/expense_category.dart';
import 'expense_category_model.dart';

/// A row of the `expenses` table.
final class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.vehicleId,
    required this.category,
    required this.amount,
    required this.date,
    required this.createdAt,
    this.odometerKm,
    this.note,
    this.receiptPath,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) => ExpenseModel(
    id: json['id'] as String,
    vehicleId: json['vehicle_id'] as String,
    category: ExpenseCategoryModel.fromJson(json['category'] as String),
    amount: (json['amount'] as num).toDouble(),
    date: DateOnly.parse(json['date'] as String),
    createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
    odometerKm: (json['odometer_km'] as num?)?.toInt(),
    note: json['note'] as String?,
    receiptPath: json['receipt_path'] as String?,
  );

  final String id;
  final String vehicleId;
  final ExpenseCategory category;
  final double amount;
  final DateTime date;
  final DateTime createdAt;
  final int? odometerKm;
  final String? note;
  final String? receiptPath;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vehicle_id': vehicleId,
    'category': ExpenseCategoryModel.toJson(category),
    'amount': amount,
    'date': DateOnly.toIso(date),
    'created_at': createdAt.toUtc().toIso8601String(),
    'odometer_km': odometerKm,
    'note': note,
    'receipt_path': receiptPath,
  };

  Expense toEntity({String? receiptUrl}) => Expense(
    id: id,
    vehicleId: vehicleId,
    category: category,
    amount: amount,
    date: date,
    createdAt: createdAt,
    odometerKm: odometerKm,
    note: note,
    receiptPath: receiptPath,
    receiptUrl: receiptUrl,
  );
}
