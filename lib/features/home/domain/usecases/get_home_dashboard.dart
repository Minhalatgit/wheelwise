import 'dart:math';

import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/date_format.dart';
import '../../../expenses/domain/entities/expense.dart';
import '../../../expenses/domain/entities/expense_month_summary.dart';
import '../../../expenses/domain/repositories/expense_repository.dart';
import '../../../fuel/domain/entities/fuel_entry.dart';
import '../../../fuel/domain/repositories/fuel_repository.dart';
import '../../../fuel/domain/usecases/calculate_fuel_average.dart';
import '../../../oil_change/domain/entities/oil_change_overview.dart';
import '../../../oil_change/domain/repositories/oil_change_repository.dart';
import '../../../trips/domain/entities/trip.dart';
import '../../../trips/domain/repositories/trip_repository.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../entities/home_activity.dart';
import '../entities/home_dashboard.dart';
import '../entities/oil_change_due.dart';

/// Home's figures for one vehicle: this month's spend, litres, distance and
/// fuel average and trips, a due oil change, and the latest fuel entries,
/// expenses and trips of this month and the one before.
class GetHomeDashboard
    implements UseCase<HomeDashboard, GetHomeDashboardParams> {
  const GetHomeDashboard(
    this._fuelRepository,
    this._expenseRepository,
    this._oilChangeRepository,
    this._calculateFuelAverage,
    this._tripRepository,
  );

  static const int recentLimit = 5;

  final FuelRepository _fuelRepository;
  final ExpenseRepository _expenseRepository;
  final OilChangeRepository _oilChangeRepository;
  final CalculateFuelAverage _calculateFuelAverage;
  final TripRepository _tripRepository;

  @override
  Future<Result<HomeDashboard>> call(GetHomeDashboardParams params) async {
    final vehicle = params.vehicle;
    final month = DateOnly.monthOf(params.today);
    final previousMonth = DateTime(month.year, month.month - 1);

    final fuelRequest = _fuelRepository.getEntries(
      vehicle.id,
      before: DateTime(month.year, month.month + 1),
    );
    final expensesRequest = _expenseRepository.getExpenses(
      vehicleId: vehicle.id,
      month: month,
    );
    final previousRequest = _expenseRepository.getExpenses(
      vehicleId: vehicle.id,
      month: previousMonth,
    );
    final oilRequest = _oilChangeRepository.getOverview(vehicle.id);

    final tripsRequest = _tripRepository.getTrips(
      vehicle.id,
      since: previousMonth,
    );

    final fuelResult = await fuelRequest;
    final expensesResult = await expensesRequest;
    final previousResult = await previousRequest;
    final oilResult = await oilRequest;
    final tripsResult = await tripsRequest;

    final List<FuelEntry> fuel;
    final List<Expense> expenses;
    final List<Expense> previousExpenses;
    final OilChangeOverview oil;
    final List<Trip> trips;
    switch (fuelResult) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final data):
        fuel = data;
    }
    switch (expensesResult) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final data):
        expenses = data;
    }
    switch (previousResult) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final data):
        previousExpenses = data;
    }
    switch (oilResult) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final data):
        oil = data;
    }
    switch (tripsResult) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final data):
        trips = data;
    }

    final average = await _calculateFuelAverage(
      CalculateFuelAverageParams(entries: fuel, month: month),
    );
    final double? averageKmPerLitre;
    switch (average) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final data):
        averageKmPerLitre = data;
    }

    final monthFuel = [
      for (final e in fuel)
        if (!e.date.isBefore(month)) e,
    ];
    final fuelSpent = monthFuel.fold(0.0, (sum, e) => sum + e.totalAmount);
    final expenseSpent = ExpenseMonthSummary.fromEntries(month, expenses).total;

    final monthTrips = [
      for (final t in trips)
        if (!t.startedAt.toLocal().isBefore(month)) t,
    ];
    // TODO(decision): the month's distance stays odometer based, because it
    // includes drives that weren't recorded; trips only fill in without it.
    final tripDistanceKm = monthTrips.isEmpty
        ? null
        : (monthTrips.fold(0, (sum, t) => sum + t.distanceM) / 1000).round();

    final recent = <HomeActivity>[
      for (final e in fuel)
        if (!e.date.isBefore(previousMonth)) FuelActivity(e),
      for (final e in [...expenses, ...previousExpenses]) ExpenseActivity(e),
      for (final t in trips) TripActivity(t),
    ]..sort((a, b) => b.date.compareTo(a.date));

    return Success(
      HomeDashboard(
        month: month,
        totalSpent: fuelSpent + expenseSpent,
        fuelLitres: monthFuel.fold(0.0, (sum, e) => sum + e.litres),
        distanceKm:
            _distance(month, [
              for (final e in fuel) (e.date, e.odometerKm),
              for (final e in [...expenses, ...previousExpenses])
                if (e.odometerKm case final km?) (e.date, km),
              for (final change in oil.history)
                (change.date, change.odometerKm),
            ]) ??
            tripDistanceKm,
        tripCount: monthTrips.length,
        averageKmPerLitre: averageKmPerLitre,
        oilChangeDue: _oilChangeDue(oil, vehicle, params.today),
        recent: recent.take(recentLimit).toList(),
      ),
    );
  }

  /// From the highest reading before [month] (else the month's lowest) to the
  /// month's highest.
  static int? _distance(DateTime month, List<(DateTime, int)> readings) {
    final nextMonth = DateTime(month.year, month.month + 1);
    final before = [
      for (final (date, km) in readings)
        if (date.isBefore(month)) km,
    ];
    final during = [
      for (final (date, km) in readings)
        if (!date.isBefore(month) && date.isBefore(nextMonth)) km,
    ];
    if (during.isEmpty || (before.isEmpty && during.length < 2)) return null;
    final start = before.isEmpty ? during.reduce(min) : before.reduce(max);
    final distance = during.reduce(max) - start;
    return distance < 0 ? null : distance;
  }

  /// Due when the distance is within the reminder range, or the time reminder
  /// is on and its date has come.
  static OilChangeDue? _oilChangeDue(
    OilChangeOverview oil,
    Vehicle vehicle,
    DateTime today,
  ) {
    final kmLeft = oil.kmLeft(
      odometerKm: vehicle.odometerKm,
      intervalKm: vehicle.oilIntervalKm,
    );
    if (kmLeft == null) return null;
    final timeDate = oil.timeDueDate;
    final timeDue =
        oil.settings.timeReminder &&
        timeDate != null &&
        !DateOnly.of(today).isBefore(timeDate);
    final kmDue = oil.isDueSoon(
      odometerKm: vehicle.odometerKm,
      intervalKm: vehicle.oilIntervalKm,
    );
    return kmDue || timeDue
        ? OilChangeDue(kmLeft: kmLeft, intervalKm: vehicle.oilIntervalKm)
        : null;
  }
}

final class GetHomeDashboardParams extends Equatable {
  const GetHomeDashboardParams({required this.vehicle, required this.today});

  final Vehicle vehicle;
  final DateTime today;

  @override
  List<Object?> get props => [vehicle, today];
}
