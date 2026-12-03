import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/vehicles/data/models/vehicle_details_model.dart';
import 'package:wheelwise/features/vehicles/domain/entities/fuel_type.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_details.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_type.dart';

import '../../vehicle_test_data.dart';

void main() {
  final json = jsonDecode(
    File('test/fixtures/vehicle_details.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('fromJson / toEntity', () {
    expect(
      VehicleDetailsModel.fromJson(json).toEntity(),
      const VehicleDetails(
        type: VehicleType.bike,
        make: 'Honda',
        model: 'CG 125',
        year: 2023,
        registrationNo: 'KHI-4567',
        fuelType: FuelType.petrol,
        odometerKm: 5400,
        oilIntervalKm: 1000,
        makeDefault: true,
      ),
    );
  });

  test('toJson writes the fixture, with is_default only when true', () {
    expect(VehicleDetailsModel.fromJson(json).toJson(), json);
  });

  test('toJson leaves out is_default when not making it the default', () {
    final out = VehicleDetailsModel.fromEntity(hondaDetails).toJson();

    expect(out.containsKey('is_default'), isFalse);
    expect(out, {...json}..remove('is_default'));
  });

  test('toJson never sends id, user_id or created_at', () {
    final out = VehicleDetailsModel.fromJson(json).toJson();

    expect(out.keys, isNot(contains('id')));
    expect(out.keys, isNot(contains('user_id')));
    expect(out.keys, isNot(contains('created_at')));
  });

  test('fromEntity round-trips', () {
    expect(
      VehicleDetailsModel.fromEntity(hondaDetails).toEntity(),
      hondaDetails,
    );
  });

  test('writes every type and fuel type as the database values', () {
    for (final (type, value) in [
      (VehicleType.car, 'car'),
      (VehicleType.bike, 'bike'),
    ]) {
      final details = VehicleDetailsModel.fromJson({...json, 'type': value});
      expect(details.type, type);
      expect(details.toJson()['type'], value);
    }
    for (final (fuel, value) in [
      (FuelType.petrol, 'petrol'),
      (FuelType.diesel, 'diesel'),
      (FuelType.cng, 'cng'),
      (FuelType.hybrid, 'hybrid'),
    ]) {
      final details = VehicleDetailsModel.fromJson({
        ...json,
        'fuel_type': value,
      });
      expect(details.fuelType, fuel);
      expect(details.toJson()['fuel_type'], value);
    }
  });
}
