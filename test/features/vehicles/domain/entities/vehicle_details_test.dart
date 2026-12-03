import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/vehicles/domain/entities/fuel_type.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_details.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_type.dart';

void main() {
  VehicleDetails details({
    String make = 'Toyota',
    String model = 'Corolla',
    int year = 2020,
    String registrationNo = 'ABC-123',
    int odometerKm = 1000,
    int oilIntervalKm = 3000,
  }) => VehicleDetails(
    type: VehicleType.car,
    make: make,
    model: model,
    year: year,
    registrationNo: registrationNo,
    fuelType: FuelType.petrol,
    odometerKm: odometerKm,
    oilIntervalKm: oilIntervalKm,
  );

  test('suggested oil intervals: 3,000 km car, 1,000 km bike', () {
    expect(VehicleType.car.defaultOilIntervalKm, 3000);
    expect(VehicleType.bike.defaultOilIntervalKm, 1000);
  });

  test('trimmed removes surrounding spaces from the text fields', () {
    expect(
      details(
        make: ' Toyota ',
        model: '  Corolla',
        registrationNo: 'ABC-123  ',
      ).trimmed(),
      details(),
    );
  });

  test('typical details are valid', () {
    expect(details().isValid, isTrue);
  });

  group('isValid is false when', () {
    final cases = <String, VehicleDetails>{
      'make is empty': details(make: ''),
      'make is longer than 50': details(make: 'a' * 51),
      'model is empty': details(model: ''),
      'model is longer than 50': details(model: 'a' * 51),
      'registration is empty': details(registrationNo: ''),
      'registration is longer than 20': details(registrationNo: 'A' * 21),
      'year is before 1950': details(year: 1949),
      'year is after 2100': details(year: 2101),
      'odometer is negative': details(odometerKm: -1),
      'odometer is above the maximum': details(odometerKm: 10000000),
      'oil interval is below 100': details(oilIntervalKm: 99),
      'oil interval is above 50,000': details(oilIntervalKm: 50001),
    };
    cases.forEach((name, value) {
      test(name, () => expect(value.isValid, isFalse));
    });
  });

  test('limits are inclusive', () {
    expect(
      details(
        make: 'a' * 50,
        model: 'a' * 50,
        registrationNo: 'A' * 20,
        year: 1950,
        odometerKm: 0,
        oilIntervalKm: 100,
      ).isValid,
      isTrue,
    );
    expect(
      details(year: 2100, odometerKm: 9999999, oilIntervalKm: 50000).isValid,
      isTrue,
    );
  });

  test('lengths count code points, as Postgres does', () {
    // 50 emoji are 100 UTF-16 code units but 50 code points.
    expect(details(make: '🚗' * 50).isValid, isTrue);
    expect(details(make: '🚗' * 51).isValid, isFalse);
  });
}
