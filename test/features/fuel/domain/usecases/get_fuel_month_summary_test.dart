import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/fuel/domain/entities/fuel_month_summary.dart';
import 'package:wheelwise/features/fuel/domain/usecases/calculate_fuel_average.dart';
import 'package:wheelwise/features/fuel/domain/usecases/get_fuel_month_summary.dart';

import '../../../../helpers/mocks/fuel_mocks.dart';
import '../../fuel_test_data.dart';

void main() {
  late MockFuelRepository repository;
  late GetFuelMonthSummary useCase;

  setUp(() {
    repository = MockFuelRepository();
    useCase = GetFuelMonthSummary(repository, const CalculateFuelAverage());
  });

  Future<Result<FuelMonthSummary>> call() => useCase(
    GetFuelMonthSummaryParams(vehicleId: 'v1', month: DateTime(2026, 12, 20)),
  );

  test('totals the month and averages from an earlier full tank', () async {
    final december3 = fuelEntry(odometerKm: 1400, litres: 32);
    final november = fuelEntry(
      id: 'f0',
      date: DateTime(2026, 11, 30),
      odometerKm: 1000,
    );
    when(() => repository.getEntries('v1', before: DateTime(2027)))
        .thenAnswer((_) async => Success([december3, november]));

    expect(
      await call(),
      isA<Success<FuelMonthSummary>>().having(
        (s) => s.data,
        'data',
        FuelMonthSummary(
          month: december,
          entries: [december3],
          totalLitres: 32,
          totalSpent: 9120,
          averageKmPerLitre: 12.5,
        ),
      ),
    );
  });

  test('is zero for a month without entries', () async {
    when(() => repository.getEntries('v1', before: DateTime(2027)))
        .thenAnswer((_) async => const Success([]));

    final summary = (await call() as Success<FuelMonthSummary>).data;

    expect(summary.entries, isEmpty);
    expect(summary.totalLitres, 0);
    expect(summary.totalSpent, 0);
    expect(summary.averageKmPerLitre, isNull);
  });

  test('passes a failure on', () async {
    when(() => repository.getEntries('v1', before: DateTime(2027)))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(
      await call(),
      isA<Err<FuelMonthSummary>>().having(
        (e) => e.failure,
        'failure',
        const NetworkFailure(),
      ),
    );
  });
}
