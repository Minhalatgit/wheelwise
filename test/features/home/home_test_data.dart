import 'package:wheelwise/features/expenses/domain/entities/expense.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_category.dart';
import 'package:wheelwise/features/fuel/domain/entities/fuel_entry.dart';
import 'package:wheelwise/features/home/domain/entities/home_activity.dart';
import 'package:wheelwise/features/home/domain/entities/home_dashboard.dart';
import 'package:wheelwise/features/home/domain/entities/oil_change_due.dart';

FuelEntry fuelOn(
  DateTime date,
  int odometerKm, {
  String? id,
  double litres = 10,
  double total = 2500,
}) => FuelEntry(
  id: id ?? 'f$odometerKm',
  vehicleId: 'v1',
  date: date,
  odometerKm: odometerKm,
  litres: litres,
  pricePerLitre: 250,
  totalAmount: total,
  isFullTank: true,
  station: 'PSO Clifton',
);

Expense expenseOn(
  DateTime date, {
  String id = 'e1',
  double amount = 500,
  int? odometerKm,
}) => Expense(
  id: id,
  vehicleId: 'v1',
  category: ExpenseCategory.carWash,
  amount: amount,
  date: date,
  createdAt: date,
  odometerKm: odometerKm,
);

final sampleDashboard = HomeDashboard(
  month: DateTime(2026, 12),
  totalSpent: 38450,
  fuelLitres: 92,
  distanceKm: 1140,
  averageKmPerLitre: 12.4,
  oilChangeDue: const OilChangeDue(kmLeft: 250, intervalKm: 3000),
  recent: [
    FuelActivity(fuelOn(DateTime(2026, 12, 3), 48250, id: 'f1')),
    ExpenseActivity(expenseOn(DateTime(2026, 12, 2))),
  ],
);

final emptyDashboard = HomeDashboard(
  month: DateTime(2026, 12),
  totalSpent: 0,
  fuelLitres: 0,
  recent: const [],
);
