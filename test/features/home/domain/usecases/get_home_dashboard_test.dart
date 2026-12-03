import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense.dart';
import 'package:wheelwise/features/fuel/domain/entities/fuel_entry.dart';
import 'package:wheelwise/features/fuel/domain/usecases/calculate_fuel_average.dart';
import 'package:wheelwise/features/home/domain/entities/home_activity.dart';
import 'package:wheelwise/features/home/domain/entities/home_dashboard.dart';
import 'package:wheelwise/features/home/domain/entities/oil_change_due.dart';
import 'package:wheelwise/features/home/domain/usecases/get_home_dashboard.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_change.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_change_overview.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_reminder_settings.dart';

import '../../../../helpers/mocks/expenses_mocks.dart';
import '../../../../helpers/mocks/fuel_mocks.dart';
import '../../../../helpers/mocks/oil_change_mocks.dart';
import '../../../../helpers/mocks/trips_mocks.dart';
import '../../../trips/trip_test_data.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../home_test_data.dart';

void main() {
  late MockFuelRepository fuel;
  late MockExpenseRepository expenses;
  late MockOilChangeRepository oil;
  late MockTripRepository trips;
  late GetHomeDashboard useCase;

  final today = DateTime(2026, 12, 15, 18);
  const settings = OilReminderSettings(
    kmReminder: true,
    notifyBeforeKm: 300,
    timeReminder: false,
    timeIntervalMonths: 3,
  );

  setUp(() {
    fuel = MockFuelRepository();
    expenses = MockExpenseRepository();
    oil = MockOilChangeRepository();
    trips = MockTripRepository();
    when(() => trips.getTrips('v1', since: DateTime(2026, 11)))
        .thenAnswer((_) async => const Success([]));
    useCase = GetHomeDashboard(
      fuel,
      expenses,
      oil,
      const CalculateFuelAverage(),
      trips,
    );
  });

  void stub({
    List<FuelEntry> entries = const [],
    List<Expense> thisMonth = const [],
    List<Expense> lastMonth = const [],
    List<OilChange> history = const [],
    OilReminderSettings reminders = settings,
  }) {
    when(() => fuel.getEntries('v1', before: DateTime(2027)))
        .thenAnswer((_) async => Success(entries));
    when(() => expenses.getExpenses(vehicleId: 'v1', month: DateTime(2026, 12)))
        .thenAnswer((_) async => Success(thisMonth));
    when(() => expenses.getExpenses(vehicleId: 'v1', month: DateTime(2026, 11)))
        .thenAnswer((_) async => Success(lastMonth));
    when(() => oil.getOverview('v1')).thenAnswer(
      (_) async =>
          Success(OilChangeOverview(history: history, settings: reminders)),
    );
  }

  Future<HomeDashboard> load() async {
    final result = await useCase(
      GetHomeDashboardParams(vehicle: corolla, today: today),
    );
    return (result as Success<HomeDashboard>).data;
  }

  OilChange change(DateTime date, int km) =>
      OilChange(id: 'o1', vehicleId: 'v1', date: date, odometerKm: km, cost: 0);

  test('counts this month\'s trips and lists trips as activity', () async {
    stub();
    when(() => trips.getTrips('v1', since: DateTime(2026, 11)))
        .thenAnswer((_) async => Success([sampleTrip]));

    final dashboard = await load();

    expect(dashboard.tripCount, 1);
    // Without odometer readings the recorded distance is shown.
    expect(dashboard.distanceKm, 12);
    expect(dashboard.recent, [TripActivity(sampleTrip)]);
  });

  test('fails when the trips cannot be read', () async {
    stub();
    when(() => trips.getTrips('v1', since: DateTime(2026, 11)))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    final result = await useCase(
      GetHomeDashboardParams(vehicle: corolla, today: today),
    );

    expect(result, isA<Err<HomeDashboard>>());
  });

  test('adds up this month and works out distance and average', () async {
    stub(
      entries: [
        fuelOn(DateTime(2026, 12, 10), 48200, litres: 40, total: 10000),
        fuelOn(DateTime(2026, 11, 20), 47700, litres: 30, total: 7500),
      ],
      thisMonth: [expenseOn(DateTime(2026, 12, 5), amount: 600)],
      lastMonth: [expenseOn(DateTime(2026, 11, 5), id: 'e2', amount: 9000)],
    );

    final dashboard = await load();

    expect(dashboard.month, DateTime(2026, 12));
    expect(dashboard.totalSpent, 10600);
    expect(dashboard.fuelLitres, 40);
    expect(dashboard.distanceKm, 500);
    expect(dashboard.averageKmPerLitre, 12.5);
    expect(dashboard.oilChangeDue, isNull);
  });

  test('lists the five latest entries of both months, newest first', () async {
    stub(
      entries: [
        fuelOn(DateTime(2026, 12, 10), 48200),
        fuelOn(DateTime(2026, 11, 20), 47700),
        fuelOn(DateTime(2026, 10, 1), 47000),
      ],
      thisMonth: [expenseOn(DateTime(2026, 12, 12))],
      lastMonth: [
        for (var day = 1; day <= 4; day++)
          expenseOn(DateTime(2026, 11, day), id: 'n$day'),
      ],
    );

    final recent = (await load()).recent;

    expect(recent.map((a) => a.date), [
      DateTime(2026, 12, 12),
      DateTime(2026, 12, 10),
      DateTime(2026, 11, 20),
      DateTime(2026, 11, 4),
      DateTime(2026, 11, 3),
    ]);
    expect(recent.first, isA<ExpenseActivity>());
    expect(recent[1], isA<FuelActivity>());
  });

  test('distance starts at the lowest reading without earlier ones', () async {
    stub(
      entries: [fuelOn(DateTime(2026, 12, 10), 48200)],
      thisMonth: [expenseOn(DateTime(2026, 12, 1), odometerKm: 48000)],
    );

    expect((await load()).distanceKm, 200);
  });

  test('distance is unknown with fewer than two usable readings', () async {
    stub(entries: [fuelOn(DateTime(2026, 12, 10), 48200)]);

    expect((await load()).distanceKm, isNull);
  });

  test('an oil change within the reminder range is due', () async {
    // 45500 + 3000 = 48500; the odometer is at 48250.
    stub(history: [change(DateTime(2026, 11, 1), 45500)]);

    expect(
      (await load()).oilChangeDue,
      const OilChangeDue(kmLeft: 250, intervalKm: 3000),
    );
  });

  test('a passed time reminder makes it due only when switched on', () async {
    final history = [change(DateTime(2026, 9, 1), 48000)];

    stub(history: history);
    expect((await load()).oilChangeDue, isNull);

    stub(history: history, reminders: settings.copyWith(timeReminder: true));
    expect(
      (await load()).oilChangeDue,
      const OilChangeDue(kmLeft: 2750, intervalKm: 3000),
    );
  });

  test('any repository failure is returned', () async {
    const failure = NetworkFailure();
    final params = GetHomeDashboardParams(vehicle: corolla, today: today);

    stub();
    when(() => fuel.getEntries('v1', before: DateTime(2027)))
        .thenAnswer((_) async => const Err(failure));
    expect(await useCase(params), isA<Err<HomeDashboard>>());

    stub();
    when(() => expenses.getExpenses(vehicleId: 'v1', month: DateTime(2026, 12)))
        .thenAnswer((_) async => const Err(failure));
    expect(await useCase(params), isA<Err<HomeDashboard>>());

    stub();
    when(() => expenses.getExpenses(vehicleId: 'v1', month: DateTime(2026, 11)))
        .thenAnswer((_) async => const Err(failure));
    expect(await useCase(params), isA<Err<HomeDashboard>>());

    stub();
    when(() => oil.getOverview('v1'))
        .thenAnswer((_) async => const Err(failure));
    expect(await useCase(params), isA<Err<HomeDashboard>>());
  });
}
