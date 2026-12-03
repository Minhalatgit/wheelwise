import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/notifications/data/models/notification_model.dart';
import 'package:wheelwise/features/notifications/domain/entities/notification_details.dart';
import 'package:wheelwise/features/notifications/domain/entities/notification_type.dart';

void main() {
  final json = jsonDecode(
    File('test/fixtures/notification.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  NotificationModel model(String type, Object? payload) =>
      NotificationModel.fromJson({...json, 'type': type, 'payload': payload});

  test('fromJson, toJson and toEntity match the fixture', () {
    final parsed = NotificationModel.fromJson(json);
    final entity = parsed.toEntity();

    expect(parsed.toJson(), json);
    expect(entity.id, 'n1');
    expect(entity.type, NotificationType.oilChangeDue);
    expect(entity.createdAt, DateTime.utc(2026, 12, 3, 8));
    expect(entity.isUnread, isTrue);
    expect(
      entity.details,
      const OilChangeDueDetails(vehicleName: 'Honda City', kmLeft: 680),
    );
  });

  test('reads read_at', () {
    final entity = NotificationModel.fromJson({
      ...json,
      'read_at': '2026-12-03T09:00:00+00:00',
    }).toEntity();

    expect(entity.readAt, DateTime.utc(2026, 12, 3, 9));
  });

  test('reads the details of the other types', () {
    expect(
      model('fuel_average_improved', {
        'vehicle_name': 'Honda City',
        'km_per_litre': 14,
        'previous_km_per_litre': 12.5,
      }).toEntity().details,
      const FuelAverageImprovedDetails(
        vehicleName: 'Honda City',
        kmPerLitre: 14,
        previousKmPerLitre: 12.5,
      ),
    );
    expect(
      model('trip_saved', {
        'distance_m': 14200,
        'start_label': 'Clifton',
        'end_label': '',
      }).toEntity().details,
      const TripSavedDetails(distanceKm: 14.2, startLabel: 'Clifton'),
    );
    expect(
      model('monthly_summary', {
        'month': '2026-11-01',
        'total_spent': 41200,
      }).toEntity().details,
      MonthlySummaryDetails(month: DateTime(2026, 11), totalSpent: 41200),
    );
    expect(model('welcome', <String, dynamic>{}).toEntity().details, isNull);
  });

  test('a bad payload or unknown type never throws', () {
    for (final type in [
      'oil_change_due',
      'fuel_average_improved',
      'trip_saved',
      'monthly_summary',
    ]) {
      for (final payload in <Object?>[
        null,
        'text',
        <Object?>[],
        <String, dynamic>{},
        <String, dynamic>{
          'vehicle_name': 1,
          'km_left': 'x',
          'distance_m': 'x',
          'month': 'soon',
          'total_spent': 1,
        },
      ]) {
        expect(model(type, payload).toEntity().details, isNull);
      }
    }
    expect(
      model('something_new', null).toEntity().type,
      NotificationType.unknown,
    );
  });

  test('a saved trip carries its id', () {
    final notification = NotificationModel.fromJson(const {
      'id': 'n1',
      'type': 'trip_saved',
      'payload': {'trip_id': 't1', 'distance_m': 12400},
      'created_at': '2026-12-03T04:00:00Z',
    }).toEntity();

    expect(
      notification.details,
      const TripSavedDetails(distanceKm: 12.4, tripId: 't1'),
    );
  });
}
