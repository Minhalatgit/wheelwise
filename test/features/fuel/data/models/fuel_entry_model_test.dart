import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/fuel/data/models/fuel_entry_model.dart';

import '../../fuel_test_data.dart';

void main() {
  Map<String, dynamic> fixture() =>
      jsonDecode(File('test/fixtures/fuel_entry.json').readAsStringSync())
          as Map<String, dynamic>;

  test('round-trips the fixture', () {
    final model = FuelEntryModel.fromJson(fixture());

    expect(model.date, today);
    expect(model.litres, 32.0);
    expect(model.toJson(), fixture());
  });

  test('maps to the entity', () {
    final entity = FuelEntryModel.fromJson(fixture()).toEntity();

    expect(entity.id, 'f1');
    expect(entity.vehicleId, 'v1');
    expect(entity.odometerKm, 48300);
    expect(entity.pricePerLitre, 285.5);
    expect(entity.totalAmount, 9136);
    expect(entity.isFullTank, isTrue);
    expect(entity.station, 'Shell Clifton');
  });

  test('allows no station', () {
    final model = FuelEntryModel.fromJson(fixture()..['station'] = null);

    expect(model.toEntity().station, isNull);
  });
}
