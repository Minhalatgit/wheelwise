import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/oil_change/data/models/oil_change_details_model.dart';
import 'package:wheelwise/features/oil_change/data/models/oil_change_model.dart';
import 'package:wheelwise/features/oil_change/data/models/oil_reminder_settings_model.dart';

import '../../oil_change_test_data.dart';

Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/$name.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test('OilChangeModel reads, writes and maps', () {
    final json = fixture('oil_change');
    final model = OilChangeModel.fromJson(json);

    expect(model.toEntity(), lastChange);
    expect(model.toJson(), json);
  });

  test('OilChangeDetailsModel matches the function parameters', () {
    final json = fixture('oil_change_details');

    expect(OilChangeDetailsModel.fromJson(json).toEntity(), details);
    expect(OilChangeDetailsModel.fromEntity(details).toJson(), json);
  });

  test('OilReminderSettingsModel reads, writes and maps', () {
    final json = fixture('oil_reminder_settings');

    expect(OilReminderSettingsModel.fromJson(json).toEntity(), settings);
    expect(OilReminderSettingsModel.fromEntity(settings).toJson(), json);
  });
}
