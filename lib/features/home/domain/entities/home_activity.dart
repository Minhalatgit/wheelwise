import 'package:equatable/equatable.dart';

import '../../../expenses/domain/entities/expense.dart';
import '../../../fuel/domain/entities/fuel_entry.dart';
import '../../../trips/domain/entities/trip.dart';

/// One row of Home's recent activity.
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

final class TripActivity extends HomeActivity {
  const TripActivity(this.trip);

  final Trip trip;

  @override
  DateTime get date => trip.startedAt.toLocal();

  @override
  List<Object?> get props => [trip];
}
