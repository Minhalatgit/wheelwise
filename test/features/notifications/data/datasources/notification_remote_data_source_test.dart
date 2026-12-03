@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/core/utils/date_format.dart';
import 'package:wheelwise/features/notifications/data/datasources/notification_remote_data_source.dart';
import 'package:wheelwise/features/notifications/domain/entities/notification_details.dart';
import 'package:wheelwise/features/notifications/domain/entities/notification_type.dart';

import '../../../../helpers/supabase_test_user.dart';

/// Requires `supabase start` and the variables described in
/// `test/helpers/supabase_test_user.dart`.
void main() {
  final skip = LocalSupabase.skipReason;

  Future<(SupabaseClient, NotificationRemoteDataSourceImpl)> signedIn() async {
    final client = await createSignedInTestUser();
    addTearDown(client.dispose);
    return (client, NotificationRemoteDataSourceImpl(client));
  }

  Future<String> addVehicle(SupabaseClient client) async {
    final row = await client
        .from('vehicles')
        .insert({
          'type': 'car',
          'make': 'Honda',
          'model': 'City',
          'year': 2020,
          'registration_no': 'ABC-123',
          'fuel_type': 'petrol',
          'odometer_km': 1000,
          'oil_interval_km': 3000,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  final thisMonth = DateOnly.monthOf(DateTime.now());
  final lastMonth = DateTime(thisMonth.year, thisMonth.month - 1);

  Future<void> fill(
    SupabaseClient client,
    String vehicleId,
    DateTime date,
    int km,
    double litres, {
    bool full = true,
  }) => client.from('fuel_entries').insert({
    'vehicle_id': vehicleId,
    'date': DateOnly.toIso(date),
    'odometer_km': km,
    'litres': litres,
    'price_per_litre': 280,
    'total_amount': litres * 280,
    'is_full_tank': full,
  });

  group('NotificationRemoteDataSourceImpl', skip: skip, () {
    test('lists, counts and marks own notifications only', () async {
      final (_, source) = await signedIn();
      final (_, other) = await signedIn();

      final list = await source.getNotifications();
      expect(list.single.type, 'welcome');
      expect(await source.getUnreadCount(), 1);

      await other.markRead(list.single.id);
      await other.markAllRead();
      expect(await source.getUnreadCount(), 1, reason: 'RLS');

      await source.markRead(list.single.id);
      expect(await source.getUnreadCount(), 0);
      final readAt = (await source.getNotifications()).single.readAt;
      expect(readAt, isNotNull);
      await source.markAllRead();
      expect((await source.getNotifications()).single.readAt, readAt);
    });

    test('markAllRead reads everything', () async {
      final (_, source) = await signedIn();

      await source.markAllRead();

      expect(await source.getUnreadCount(), 0);
    });
  });

  group('fuel_average_improved', skip: skip, () {
    Future<List<FuelAverageImprovedDetails?>> improvements(
      NotificationRemoteDataSource source,
    ) async => [
      for (final n in (await source.getNotifications()).map(
        (m) => m.toEntity(),
      ))
        if (n.type == NotificationType.fuelAverageImproved)
          n.details as FuelAverageImprovedDetails?,
    ];

    test('is added once, when this month beats last month', () async {
      final (client, source) = await signedIn();
      final vehicle = await addVehicle(client);
      // Last month: 300 km on 30 L = 10 km/L.
      await fill(client, vehicle, lastMonth, 1000, 20);
      await fill(client, vehicle, lastMonth, 1300, 30);
      expect(await improvements(source), isEmpty);

      // This month: 480 km on 10 L partial + 30 L = 12 km/L.
      await fill(client, vehicle, thisMonth, 1500, 10, full: false);
      expect(await improvements(source), isEmpty);
      await fill(client, vehicle, thisMonth, 1780, 30);
      await fill(client, vehicle, thisMonth, 2380, 30);

      expect(await improvements(source), [
        const FuelAverageImprovedDetails(
          vehicleName: 'Honda City',
          kmPerLitre: 12,
          previousKmPerLitre: 10,
        ),
      ]);
    });

    test('is not added when the average is not better', () async {
      final (client, source) = await signedIn();
      final vehicle = await addVehicle(client);

      await fill(client, vehicle, lastMonth, 1000, 20);
      await fill(client, vehicle, lastMonth, 1300, 30);
      await fill(client, vehicle, thisMonth, 1600, 30);

      expect(await improvements(source), isEmpty);
    });

    test('users cannot create notifications themselves', () async {
      final (client, _) = await signedIn();

      await expectLater(
        client.from('notifications').insert({'type': 'welcome'}),
        throwsA(isA<PostgrestException>()),
      );
    });
  });
}
