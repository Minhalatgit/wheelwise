import 'package:wheelwise/features/vehicles/domain/entities/fuel_type.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_details.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_type.dart';

/// Shared sample data for the vehicles tests.
final corolla = Vehicle(
  id: 'v1',
  type: VehicleType.car,
  make: 'Toyota',
  model: 'Corolla',
  year: 2020,
  registrationNo: 'ABC-123',
  fuelType: FuelType.petrol,
  odometerKm: 48250,
  oilIntervalKm: 3000,
  isDefault: true,
  createdAt: DateTime.utc(2026, 12, 1),
);

final honda = Vehicle(
  id: 'v2',
  type: VehicleType.bike,
  make: 'Honda',
  model: 'CG 125',
  year: 2023,
  registrationNo: 'KHI-4567',
  fuelType: FuelType.petrol,
  odometerKm: 5400,
  oilIntervalKm: 1000,
  isDefault: false,
  createdAt: DateTime.utc(2026, 12, 2),
);

const hondaDetails = VehicleDetails(
  type: VehicleType.bike,
  make: 'Honda',
  model: 'CG 125',
  year: 2023,
  registrationNo: 'KHI-4567',
  fuelType: FuelType.petrol,
  odometerKm: 5400,
  oilIntervalKm: 1000,
);

extension VehicleTestCopy on Vehicle {
  /// A copy with only the default flag changed.
  Vehicle copyWithDefault(bool value) => _copy(isDefault: value);

  /// A copy with only the odometer changed.
  Vehicle copyWithOdometer(int km) => _copy(odometerKm: km);

  /// A copy with only the oil interval changed.
  Vehicle copyWithOilInterval(int km) => _copy(oilIntervalKm: km);

  Vehicle _copy({bool? isDefault, int? odometerKm, int? oilIntervalKm}) =>
      Vehicle(
        id: id,
        type: type,
        make: make,
        model: model,
        year: year,
        registrationNo: registrationNo,
        fuelType: fuelType,
        odometerKm: odometerKm ?? this.odometerKm,
        oilIntervalKm: oilIntervalKm ?? this.oilIntervalKm,
        isDefault: isDefault ?? this.isDefault,
        createdAt: createdAt,
      );
}
