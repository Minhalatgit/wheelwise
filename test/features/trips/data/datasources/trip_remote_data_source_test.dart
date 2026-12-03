@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/trips/data/datasources/trip_remote_data_source.dart';
import 'package:wheelwise/features/trips/data/models/trip_model.dart';

import '../../../../helpers/supabase_test_user.dart';

void main() {
  final skip = LocalSupabase.skipReason;

  Future<String> addVehicle(SupabaseClient client) async {
    final row = await client
        .from('vehicles')
        .insert({
          'type': 'car',
          'make': 'Toyota',
          'model': 'Corolla',
          'year': 2020,
          'registration_no': 'ABC-123',
          'fuel_type': 'petrol',
          'odometer_km': 10000,
          'oil_interval_km': 3000,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  var counter = 0;
  String newId() {
    final n = (DateTime.now().microsecondsSinceEpoch + counter++)
        .toRadixString(16)
        .padLeft(12, '0');
    return '00000000-0000-4000-8000-${n.substring(n.length - 12)}';
  }

  TripModel trip(String vehicleId, {String? id, DateTime? start}) {
    final startedAt = start ?? DateTime.utc(2026, 12, 3, 4);
    return TripModel(
      id: id ?? newId(),
      vehicleId: vehicleId,
      startedAt: startedAt,
      endedAt: startedAt.add(const Duration(minutes: 24)),
      distanceM: 12400,
      durationS: 1440,
      polyline: '_p~iF~ps|U_ulLnnqC',
      startLabel: 'Clifton',
      endLabel: 'DHA Phase 6',
    );
  }

  group('trips', skip: skip, () {
    late SupabaseClient client;
    late TripRemoteDataSource dataSource;
    late String vehicleId;

    setUp(() async {
      client = await createSignedInTestUser();
      dataSource = TripRemoteDataSourceImpl(client);
      vehicleId = await addVehicle(client);
    });

    tearDown(() => client.dispose());

    test('saves and reads a trip with its route', () async {
      final saved = trip(vehicleId);
      await dataSource.saveTrip(saved);

      expect(await dataSource.getTrip(saved.id), saved);
    });

    test('lists newest first without routes, from a time', () async {
      final older = trip(vehicleId, start: DateTime.utc(2026, 11, 1));
      final newer = trip(vehicleId);
      await dataSource.saveTrip(older);
      await dataSource.saveTrip(newer);

      final all = await dataSource.getTrips(vehicleId);
      final since = await dataSource.getTrips(
        vehicleId,
        since: DateTime.utc(2026, 12),
      );

      expect(all.map((t) => t.id), [newer.id, older.id]);
      expect(all.first.polyline, isNull);
      expect(since.map((t) => t.id), [newer.id]);
    });

    test('saving the same trip again adds nothing', () async {
      final saved = trip(vehicleId);
      await dataSource.saveTrip(saved);
      await dataSource.saveTrip(saved);

      expect(await dataSource.getTrips(vehicleId), hasLength(1));
      final notifications = await client
          .from('notifications')
          .select()
          .eq('type', 'trip_saved');
      expect(notifications, hasLength(1));
      expect(notifications.single['payload'], {
        'trip_id': saved.id,
        'vehicle_id': vehicleId,
        'distance_m': 12400,
        'start_label': 'Clifton',
        'end_label': 'DHA Phase 6',
      });
    });

    test('a trip does not change the odometer', () async {
      await dataSource.saveTrip(trip(vehicleId));

      final row = await client
          .from('vehicles')
          .select('odometer_km')
          .eq('id', vehicleId)
          .single();
      expect(row['odometer_km'], 10000);
    });

    test('deletes a trip, and reports one that is gone', () async {
      final saved = trip(vehicleId);
      await dataSource.saveTrip(saved);

      await dataSource.deleteTrip(saved.id);

      await expectLater(
        dataSource.getTrip(saved.id),
        throwsA(isA<NotFoundException>()),
      );
      await expectLater(
        dataSource.deleteTrip(saved.id),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('RLS hides trips from, and protects them against, others', () async {
      final saved = trip(vehicleId);
      await dataSource.saveTrip(saved);
      final other = await createSignedInTestUser();
      addTearDown(other.dispose);
      final theirs = TripRemoteDataSourceImpl(other);

      expect(await theirs.getTrips(vehicleId), isEmpty);
      await expectLater(
        theirs.getTrip(saved.id),
        throwsA(isA<NotFoundException>()),
      );
      await expectLater(
        theirs.deleteTrip(saved.id),
        throwsA(isA<NotFoundException>()),
      );
      expect(
        await other
            .from('trips')
            .update({'distance_m': 1})
            .eq('id', saved.id)
            .select(),
        isEmpty,
      );
      // Not into someone else's vehicle.
      await expectLater(
        theirs.saveTrip(trip(vehicleId)),
        throwsA(isA<PermissionException>()),
      );
      expect((await dataSource.getTrip(saved.id)).distanceM, 12400);
    });

    test('signed out: cannot save', () async {
      final anonymous = LocalSupabase.anonymousClient();
      addTearDown(anonymous.dispose);

      await expectLater(
        TripRemoteDataSourceImpl(anonymous).saveTrip(trip(vehicleId)),
        throwsA(isA<PermissionException>()),
      );
    });
  });

  group('monthly summary', skip: skip, () {
    // A month no other test writes to, so reruns and parallel runs stay apart.
    const month = '2020-03-01';

    test('adds one notification per user who spent something', () async {
      final client = await createSignedInTestUser();
      addTearDown(client.dispose);
      final quiet = await createSignedInTestUser();
      addTearDown(quiet.dispose);
      final admin = LocalSupabase.serviceClient();
      addTearDown(admin.dispose);
      final vehicleId = await addVehicle(client);
      await client.from('fuel_entries').insert({
        'vehicle_id': vehicleId,
        'date': '2020-03-10',
        'odometer_km': 10100,
        'litres': 10,
        'price_per_litre': 250,
        'total_amount': 2500,
      });
      for (final (date, amount) in [('2020-03-31', 800), ('2020-04-01', 99)]) {
        await client.from('expenses').insert({
          'vehicle_id': vehicleId,
          'category': 'parking',
          'amount': amount,
          'date': date,
        });
      }

      await admin.rpc<void>(
        'add_monthly_summary_notifications',
        params: {'p_month': month},
      );
      await admin.rpc<void>(
        'add_monthly_summary_notifications',
        params: {'p_month': month},
      );

      final mine = await client
          .from('notifications')
          .select()
          .eq('type', 'monthly_summary');
      expect(mine, hasLength(1));
      expect(mine.single['payload'], {'month': month, 'total_spent': 3300});
      expect(
        await quiet
            .from('notifications')
            .select()
            .eq('type', 'monthly_summary'),
        isEmpty,
      );
    });

    test('users cannot run the job', () async {
      final client = await createSignedInTestUser();
      addTearDown(client.dispose);

      await expectLater(
        client.rpc<void>(
          'add_monthly_summary_notifications',
          params: {'p_month': month},
        ),
        throwsA(isA<PostgrestException>()),
      );
    });
  });
}
