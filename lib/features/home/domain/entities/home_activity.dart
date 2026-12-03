import 'package:equatable/equatable.dart';

import '../../../expenses/domain/entities/expense.dart';
import '../../../fuel/domain/entities/fuel_entry.dart';

/// One row of Home's recent activity. Trips join in phase 2.
sealed class HomeActivity extends Equatable {
  const HomeActivity();

  DateTime get date;
}

final class FuelActivity extends HomeActivity {
  const FuelActivity(this.entry);

  final FuelEntry entry;

  @override
  DateTime get date => entry.date;

  @override
  List<Object?> get props => [entry];
}

final class ExpenseActivity extends HomeActivity {
  const ExpenseActivity(this.expense);

  final Expense expense;

  @override
  DateTime get date => expense.date;

  @override
  List<Object?> get props => [expense];
}
