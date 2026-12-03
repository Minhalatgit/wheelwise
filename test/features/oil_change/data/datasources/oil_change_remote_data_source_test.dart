@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/oil_change/data/datasources/oil_change_remote_data_source.dart';
import 'package:wheelwise/features/oil_change/data/models/oil_change_details_model.dart';
import 'package:wheelwise/features/oil_change/data/models/oil_reminder_settings_model.dart';

import '../../../../helpers/supabase_test_user.dart';

/// Requires `supabase start` and the variables described in
/// `test/helpers/supabase_test_user.dart`.
void main() {
  final skip = LocalSupabase.skipReason;

  /// A fresh user with one vehicle at 10,000 km, 3,000 km interval.
  Future<(SupabaseClient, OilChangeRemoteDataSourceImpl, String)>
  signedIn() async {
    final client = await createSignedInTestUser();
    addTearDown(client.dispose);
    final vehicle = await client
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
    return (
      client,
      OilChangeRemoteDataSourceImpl(client),
      vehicle['id'] as String,
    );
  }

  OilChangeDetailsModel change(
    String vehicleId, {
    int km = 10000,
    double cost = 7800,
    DateTime? date,
  }) => OilChangeDetailsModel(
    vehicleId: vehicleId,
    date: date ?? DateTime(2026, 12, 3),
    odometerKm: km,
    cost: cost,
    oilDescription: 'Zic X7',
  );

  Future<List<Map<String, dynamic>>> dueNotices(SupabaseClient client) => client
      .from('notifications')
      .select('payload')
      .eq('type', 'oil_change_due');

  Future<void> drive(SupabaseClient client, String id, int km) =>
      client.from('vehicles').update({'odometer_km': km}).eq('id', id);

  group('OilChangeRemoteDataSourceImpl', skip: skip, () {
    test('logs a change with its expense, and deletes both', () async {
      final (client, source, id) = await signedIn();

      await source.logOilChange(change(id));

      final logged = (await source.getOilChanges(id)).single;
      expect(logged.odometerKm, 10000);
      expect(logged.cost, 7800);
      expect(logged.oilDescription, 'Zic X7');
      expect(await client.from('expenses').select(), hasLength(1));

      await source.deleteOilChange(logged.id);

      expect(await source.getOilChanges(id), isEmpty);
      expect(await client.from('expenses').select(), isEmpty);
      expect(
        source.deleteOilChange(logged.id),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('reads and updates reminder settings', () async {
      final (_, source, id) = await signedIn();

      final defaults = await source.getReminderSettings(id);
      expect(defaults.kmReminder, isTrue);
      expect(defaults.notifyBeforeKm, 300);
      expect(defaults.timeReminder, isFalse);
      expect(defaults.timeIntervalMonths, 3);

      await source.updateReminderSettings(
        id,
        const OilReminderSettingsModel(
          kmReminder: false,
          notifyBeforeKm: 300,
          timeReminder: true,
          timeIntervalMonths: 3,
        ),
      );
      final updated = await source.getReminderSettings(id);
      expect(updated.kmReminder, isFalse);
      expect(updated.timeReminder, isTrue);
    });

    test('notifies once per cycle when the change is due soon', () async {
      final (client, source, id) = await signedIn();
      // Nothing logged: no countdown.
      await drive(client, id, 20000);
      expect(await dueNotices(client), isEmpty);

      await source.logOilChange(change(id, km: 20000));
      await drive(client, id, 22699);
      expect(await dueNotices(client), isEmpty);

      await drive(client, id, 22700);
      await drive(client, id, 22900);

      final notices = await dueNotices(client);
      expect(notices.single['payload'], {
        'vehicle_id': id,
        'vehicle_name': 'Toyota Corolla',
        'km_left': 300,
      });
    });

    test('logging a change that raises the odometer does not report the '
        'old cycle', () async {
      final (client, source, id) = await signedIn();
      await source.logOilChange(change(id, date: DateTime(2026, 9)));

      await source.logOilChange(change(id, km: 15000));

      expect(await dueNotices(client), isEmpty);
    });

    test('does not notify when the km reminder is off', () async {
      final (client, source, id) = await signedIn();
      await source.updateReminderSettings(
        id,
        const OilReminderSettingsModel(
          kmReminder: false,
          notifyBeforeKm: 300,
          timeReminder: false,
          timeIntervalMonths: 3,
        ),
      );
      await source.logOilChange(change(id));
      await drive(client, id, 14000);

      expect(await dueNotices(client), isEmpty);
    });

    test('deleting a vehicle with oil changes succeeds', () async {
      final (client, source, id) = await signedIn();
      await source.logOilChange(change(id));

      await client.from('vehicles').delete().eq('id', id);

      expect(await source.getOilChanges(id), isEmpty);
    });

    test('deleting a user with oil changes succeeds', () async {
      final (client, source, id) = await signedIn();
      await source.logOilChange(change(id));
      await drive(client, id, 14000);

      await expectLater(deleteTestUser(client.auth.currentUser!.id), completes);
    });

    test("another user can't read, change or delete them", () async {
      final (_, source, id) = await signedIn();
      await source.logOilChange(change(id));
      final changeId = (await source.getOilChanges(id)).single.id;
      final (otherClient, other, _) = await signedIn();

      expect(await other.getOilChanges(id), isEmpty);
      await expectLater(
        other.deleteOilChange(changeId),
        throwsA(isA<NotFoundException>()),
      );
      await expectLater(
        other.getReminderSettings(id),
        throwsA(isA<NotFoundException>()),
      );
      await expectLater(
        other.logOilChange(change(id)),
        throwsA(isA<PermissionException>()),
      );
      await expectLater(
        otherClient.rpc(
          'add_oil_change_due_notification',
          params: {'p_vehicle_id': id},
        ),
        throwsA(isA<PostgrestException>()),
      );
      expect(await source.getOilChanges(id), hasLength(1));
    });
  });
}
