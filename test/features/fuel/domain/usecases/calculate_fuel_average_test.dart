import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/fuel/domain/entities/fuel_entry.dart';
import 'package:wheelwise/features/fuel/domain/usecases/calculate_fuel_average.dart';

import '../../fuel_test_data.dart';

void main() {
  const calculate = CalculateFuelAverage();

  FuelEntry fill(
    int odometerKm,
    double litres, {
    bool full = true,
    DateTime? date,
  }) => fuelEntry(
    id: '$odometerKm',
    odometerKm: odometerKm,
    litres: litres,
    isFullTank: full,
    date: date ?? today,
  );

  Future<double?> average(List<FuelEntry> entries) async {
    final result = await calculate(
      CalculateFuelAverageParams(entries: entries, month: december),
    );
    return (result as Success<double?>).data;
  }

  test('is null without two full tanks', () async {
    expect(await average([]), isNull);
    expect(await average([fill(1000, 30)]), isNull);
    expect(
      await average([fill(1000, 30), fill(1300, 20, full: false)]),
      isNull,
    );
  });

  test('divides the distance by the fuel of the closing full tank', () async {
    expect(await average([fill(1000, 30), fill(1400, 32)]), 12.5);
  });

  test('counts partial fills between the full tanks, in any order', () async {
    expect(
      await average([
        fill(1500, 30),
        fill(1000, 40),
        fill(1200, 10, full: false),
      ]),
      12.5,
    );
  });

  test('ignores partial fills before the first and after the last', () async {
    expect(
      await average([
        fill(900, 5, full: false),
        fill(1000, 30),
        fill(1400, 32),
        fill(1500, 8, full: false),
      ]),
      12.5,
    );
  });

  test('weighs several stretches by their litres', () async {
    expect(await average([fill(1000, 30), fill(1100, 10), fill(1400, 15)]), 16);
  });

  test('a stretch counts for the month of its closing full tank', () async {
    final november = DateTime(2026, 11, 28);

    expect(
      await average([fill(1000, 30, date: november), fill(1400, 32)]),
      12.5,
    );
    expect(
      await average([
        fill(600, 30, date: november),
        fill(1000, 20, date: november),
      ]),
      isNull,
    );
  });

  test('skips a stretch without distance', () async {
    expect(await average([fill(1000, 30), fill(1000, 5)]), isNull);
  });
}
