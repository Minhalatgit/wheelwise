import 'dart:typed_data';

import 'package:wheelwise/core/media/domain/entities/picked_image.dart';
import 'package:wheelwise/features/expenses/data/models/expense_model.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_category.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_details.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_month_summary.dart';

final december = DateTime(2026, 12);
final today = DateTime(2026, 12, 3);
final createdAt = DateTime.utc(2026, 12, 2, 10);

final carWash = Expense(
  id: 'e1',
  vehicleId: 'v1',
  category: ExpenseCategory.carWash,
  amount: 800,
  date: DateTime(2026, 12, 2),
  createdAt: createdAt,
);

final service = Expense(
  id: 'e2',
  vehicleId: 'v1',
  category: ExpenseCategory.service,
  amount: 7800,
  date: DateTime(2026, 12, 1),
  createdAt: createdAt,
  odometerKm: 45000,
  note: 'Shell Helix',
  receiptPath: 'u1/1.jpg',
);

final summary = ExpenseMonthSummary.fromEntries(december, [carWash, service]);
final emptySummary = ExpenseMonthSummary.fromEntries(december, const []);

final details = ExpenseDetails(
  vehicleId: 'v1',
  category: ExpenseCategory.parking,
  amount: 150,
  date: DateTime(2026, 12, 1),
);

final photo = PickedImage(
  bytes: Uint8List.fromList([1, 2, 3]),
  fileName: 'receipt.jpg',
  mimeType: 'image/jpeg',
);

final serviceModel = ExpenseModel(
  id: service.id,
  vehicleId: service.vehicleId,
  category: service.category,
  amount: service.amount,
  date: service.date,
  createdAt: service.createdAt,
  odometerKm: service.odometerKm,
  note: service.note,
  receiptPath: service.receiptPath,
);
