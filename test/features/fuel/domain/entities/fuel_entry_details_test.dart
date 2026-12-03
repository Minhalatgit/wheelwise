import 'package:flutter_test/flutter_test.dart';

import '../../fuel_test_data.dart';

void main() {
  test('total is litres times price, rounded to two decimals', () {
    expect(fuelDetails().totalAmount, 9120);
    expect(
      fuelDetails(litres: 10.55, pricePerLitre: 283.33).totalAmount,
      2989.13,
    );
  });

  test('trimmed drops the time and an empty station', () {
    final trimmed = fuelDetails(
      date: DateTime(2026, 12, 3, 18, 30),
      station: '   ',
    ).trimmed();

    expect(trimmed.date, today);
    expect(trimmed.station, isNull);
    expect(fuelDetails(station: ' PSO ').trimmed().station, 'PSO');
  });

  test('checks the limits', () {
    expect(fuelDetails().isValid, isTrue);
    expect(fuelDetails(station: null).isValid, isTrue);
    for (final invalid in [
      fuelDetails(odometerKm: -1),
      fuelDetails(odometerKm: 10000000),
      fuelDetails(litres: 0),
      fuelDetails(litres: 1000.01),
      fuelDetails(pricePerLitre: 0),
      fuelDetails(pricePerLitre: 100001),
      fuelDetails(station: 'x' * 81),
    ]) {
      expect(invalid.isValid, isFalse, reason: '$invalid');
    }
  });
}
