import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/vehicles/data/models/vehicle_model.dart';
import 'package:wheelwise/features/vehicles/domain/entities/fuel_type.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_type.dart';

void main() {
  final json = jsonDecode(
    File('test/fixtures/vehicle.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final createdAt = DateTime.utc(2026, 12, 3, 10, 15, 30, 123);

  test('fromJson reads every column, with created_at in UTC', () {
    final model = VehicleModel.fromJson(json);

    expect(model.id, '3f1c2b4a-5d6e-4f70-8a9b-0c1d2e3f4a5b');
    expect(model.type, VehicleType.car);
    expect(model.make, 'Toyota');
    expect(model.model, 'Corolla');
    expect(model.year, 2020);
    expect(model.registrationNo, 'ABC-123');
    expect(model.fuelType, FuelType.petrol);
    expect(model.odometerKm, 48250);
    expect(model.oilIntervalKm, 3000);
    expect(model.isDefault, isTrue);
    expect(model.createdAt, createdAt);
    expect(model.createdAt.isUtc, isTrue);
  });

  test('fromJson reads every type and fuel type', () {
    for (final (value, type) in [
      ('car', VehicleType.car),
      ('bike', VehicleType.bike),
    ]) {
      expect(VehicleModel.fromJson({...json, 'type': value}).type, type);
    }
    for (final (value, fuel) in [
      ('petrol', FuelType.petrol),
      ('diesel', FuelType.diesel),
      ('cng', FuelType.cng),
      ('hybrid', FuelType.hybrid),
    ]) {
      expect(
        VehicleModel.fromJson({...json, 'fuel_type': value}).fuelType,
        fuel,
      );
    }
  });

  test('fromJson rejects unknown enum values', () {
    expect(
      () => VehicleModel.fromJson({...json, 'type': 'truck'}),
      throwsFormatException,
    );
    expect(
      () => VehicleModel.fromJson({...json, 'fuel_type': 'electric'}),
      throwsFormatException,
    );
  });

  test('toJson writes the same values', () {
    final out = VehicleModel.fromJson(json).toJson();

    for (final key in [
      'id',
      'type',
      'make',
      'model',
      'year',
      'registration_no',
      'fuel_type',
      'odometer_km',
      'oil_interval_km',
      'is_default',
    ]) {
      expect(out[key], json[key], reason: key);
    }
    expect(DateTime.parse(out['created_at'] as String), createdAt);
  });

  test('toEntity', () {
    expect(
      VehicleModel.fromJson(json).toEntity(),
      Vehicle(
        id: '3f1c2b4a-5d6e-4f70-8a9b-0c1d2e3f4a5b',
        type: VehicleType.car,
        make: 'Toyota',
        model: 'Corolla',
        year: 2020,
        registrationNo: 'ABC-123',
        fuelType: FuelType.petrol,
        odometerKm: 48250,
        oilIntervalKm: 3000,
        isDefault: true,
        createdAt: createdAt,
      ),
    );
  });
}
