import 'package:wheelwise/features/vehicles/domain/entities/fuel_type.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_catalog.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_details.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_selection.dart';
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

  /// A copy with another make and model.
  Vehicle copyWithMakeModel(String make, String model) =>
      _copy(make: make, model: model);

  Vehicle _copy({
    bool? isDefault,
    int? odometerKm,
    int? oilIntervalKm,
    String? make,
    String? model,
  }) => Vehicle(
    id: id,
    type: type,
    make: make ?? this.make,
    model: model ?? this.model,
    year: year,
    registrationNo: registrationNo,
    fuelType: fuelType,
    odometerKm: odometerKm ?? this.odometerKm,
    oilIntervalKm: oilIntervalKm ?? this.oilIntervalKm,
    isDefault: isDefault ?? this.isDefault,
    createdAt: createdAt,
  );
}

/// A small catalog for the form tests.
const testCatalog = VehicleCatalog({
  VehicleType.car: {
    'Honda': ['Civic'],
    'Toyota': ['Corolla', 'Yaris'],
  },
  VehicleType.bike: {
    'Honda': ['CD 70', 'CG 125'],
    'Suzuki': ['GS 150'],
  },
});

/// A selection of [vehicle] among [vehicles] (just [vehicle] by default).
VehicleSelection selectionOf(Vehicle? vehicle, {List<Vehicle>? vehicles}) =>
    VehicleSelection(
      selected: vehicle,
      vehicles: vehicles ?? (vehicle == null ? const [] : [vehicle]),
    );
