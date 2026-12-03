import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/fuel/data/models/fuel_entry_details_model.dart';

import '../../fuel_test_data.dart';

void main() {
  Map<String, dynamic> fixture() => jsonDecode(
    File('test/fixtures/fuel_entry_details.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('writes the columns, with the total and without id or user_id', () {
    final json = FuelEntryDetailsModel.fromEntity('v1', fuelDetails()).toJson();

    expect(json, fixture());
  });

  test('reads the fixture back into the entity', () {
    expect(FuelEntryDetailsModel.fromJson(fixture()).toEntity(), fuelDetails());
  });
}
