@Tags(['integration'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/supabase_test_user.dart';

/// Verifies the v1 schema from `supabase/migrations/`: triggers, the
/// `log_oil_change` function, RLS on tables and storage. Feature branches
/// test their own data sources; this covers the shared database rules.
///
/// Requires `supabase start` and the variables described in
/// `test/helpers/supabase_test_user.dart`.
void main() {
  final skip = LocalSupabase.skipReason;

  // Each vehicle needs its own plate (unique per user).
  var plates = 0;

  Map<String, Object?> vehicle({bool? isDefault}) => {
    'type': 'car',
    'make': 'Toyota',
    'model': 'Corolla',
    'year': 2020,
    'registration_no': 'ABC-${++plates}',
    'fuel_type': 'petrol',
    'odometer_km': 10000,
    'oil_interval_km': 3000,
    'is_default': ?isDefault,
  };

  Future<Map<String, dynamic>> addVehicle(
    SupabaseClient client, {
    bool? isDefault,
  }) => client
      .from('vehicles')
      .insert(vehicle(isDefault: isDefault))
      .select()
      .single();

  Future<Map<String, dynamic>> getVehicle(SupabaseClient client, String id) =>
      client.from('vehicles').select().eq('id', id).single();

  Matcher postgrestCode(String code) =>
      isA<PostgrestException>().having((e) => e.code, 'code', code);

  group('sign-up', skip: skip, () {
    test(
      'creates the profile from metadata and a welcome notification',
      () async {
        final client = await createSignedInTestUser(
          metadata: {
            'full_name': 'Ayesha Khan',
            'phone': '0300 1234567',
            'accepted_terms': 'true',
          },
        );
        final uid = client.auth.currentUser!.id;

        final profile = await client
            .from('profiles')
            .select()
            .eq('id', uid)
            .single();
        expect(profile['full_name'], 'Ayesha Khan');
        expect(profile['phone'], '0300 1234567');
        expect(profile['accepted_terms_at'], isNotNull);

        final notifications = await client.from('notifications').select();
        expect(notifications.map((n) => n['type']), ['welcome']);
      },
    );
  });

  group('vehicles', skip: skip, () {
    test('the first vehicle becomes the default', () async {
      final client = await createSignedInTestUser();

      final first = await addVehicle(client);

      expect(first['is_default'], isTrue);
      expect(first['user_id'], client.auth.currentUser!.id);
    });

    test('making another vehicle the default clears the old one', () async {
      final client = await createSignedInTestUser();
      final first = await addVehicle(client);
      final second = await addVehicle(client);
      expect(second['is_default'], isFalse);

      await client
          .from('vehicles')
          .update({'is_default': true})
          .eq('id', second['id'] as String);

      expect(
        (await getVehicle(client, first['id'] as String))['is_default'],
        isFalse,
      );
      expect(
        (await getVehicle(client, second['id'] as String))['is_default'],
        isTrue,
      );
    });

    test('deleting the default makes another vehicle the default', () async {
      final client = await createSignedInTestUser();
      final first = await addVehicle(client);
      final second = await addVehicle(client);

      await client.from('vehicles').delete().eq('id', first['id'] as String);

      expect(
        (await getVehicle(client, second['id'] as String))['is_default'],
        isTrue,
      );
    });

    test('deleting a user who owns vehicles removes them', () async {
      final owner = await createSignedInTestUser();
      final userId = owner.auth.currentUser!.id;
      final first = await addVehicle(owner);
      await addVehicle(owner);

      // Used to fail: the cascade ran the reassign-default trigger as
      // supabase_auth_admin, which has no access to vehicles.
      await deleteTestUser(userId);

      final admin = LocalSupabase.serviceClient();
      addTearDown(admin.dispose);
      expect(
        await admin.from('vehicles').select('id').eq('user_id', userId),
        isEmpty,
      );
      expect(
        await admin
            .from('vehicles')
            .select('id')
            .eq('id', first['id'] as String),
        isEmpty,
      );
    });

    test('other users cannot see them', () async {
      final owner = await createSignedInTestUser();
      final other = await createSignedInTestUser();
      await addVehicle(owner);

      expect(await other.from('vehicles').select(), isEmpty);
    });
  });

  group('entries', skip: skip, () {
    test('a fuel entry raises the odometer but never lowers it', () async {
      final client = await createSignedInTestUser();
      final car = await addVehicle(client);
      final id = car['id'] as String;

      Future<void> addFuel(int odometer) => client.from('fuel_entries').insert({
        'vehicle_id': id,
        'date': '2026-12-01',
        'odometer_km': odometer,
        'litres': 30,
        'price_per_litre': 270,
        'total_amount': 8100,
      });

      await addFuel(10500);
      expect((await getVehicle(client, id))['odometer_km'], 10500);

      await addFuel(10200);
      expect((await getVehicle(client, id))['odometer_km'], 10500);
    });

    test("cannot be added to another user's vehicle", () async {
      final owner = await createSignedInTestUser();
      final other = await createSignedInTestUser();
      final car = await addVehicle(owner);

      await expectLater(
        other.from('fuel_entries').insert({
          'vehicle_id': car['id'],
          'date': '2026-12-01',
          'odometer_km': 10100,
          'litres': 10,
          'price_per_litre': 270,
          'total_amount': 2700,
        }),
        throwsA(postgrestCode('42501')),
      );
    });

    test(
      'log_oil_change writes the oil change and a Service expense',
      () async {
        final client = await createSignedInTestUser();
        final car = await addVehicle(client);

        final oilChange = await client.rpc<Map<String, dynamic>>(
          'log_oil_change',
          params: {
            'p_vehicle_id': car['id'],
            'p_date': '2026-12-02',
            'p_odometer_km': 13000,
            'p_oil_description': 'Shell Helix 5W-30',
            'p_cost': 6500,
          },
        );

        final expense = await client
            .from('expenses')
            .select()
            .eq('id', oilChange['expense_id'] as String)
            .single();
        expect(expense['category'], 'service');
        expect(expense['amount'], 6500);
        expect(
          (await getVehicle(client, car['id'] as String))['odometer_km'],
          13000,
        );
      },
    );

    test('log_oil_change with no cost creates no expense', () async {
      final client = await createSignedInTestUser();
      final car = await addVehicle(client);

      final oilChange = await client.rpc<Map<String, dynamic>>(
        'log_oil_change',
        params: {
          'p_vehicle_id': car['id'],
          'p_date': '2026-12-02',
          'p_odometer_km': 13000,
          'p_oil_description': null,
          'p_cost': 0,
        },
      );

      expect(oilChange['expense_id'], isNull);
      expect(await client.from('expenses').select(), isEmpty);
    });
  });

  group('help', skip: skip, () {
    test('FAQs are readable without signing in', () async {
      final client = LocalSupabase.anonymousClient();

      expect(await client.from('faqs').select(), isNotEmpty);
    });
  });

  group('storage', skip: skip, () {
    final bytes = Uint8List.fromList(List.filled(16, 1));
    const options = FileOptions(contentType: 'image/jpeg');

    test('users can upload to their own folder only', () async {
      final client = await createSignedInTestUser();
      final uid = client.auth.currentUser!.id;
      final bucket = client.storage.from('receipts');

      await bucket.uploadBinary(
        '$uid/receipt.jpg',
        bytes,
        fileOptions: options,
      );

      await expectLater(
        bucket.uploadBinary(
          '00000000-0000-0000-0000-000000000000/receipt.jpg',
          bytes,
          fileOptions: options,
        ),
        throwsA(isA<StorageException>()),
      );
    });

    test("users cannot read another user's files", () async {
      final owner = await createSignedInTestUser();
      final other = await createSignedInTestUser();
      final path = '${owner.auth.currentUser!.id}/avatar.jpg';
      await owner.storage
          .from('avatars')
          .uploadBinary(path, bytes, fileOptions: options);

      await expectLater(
        other.storage.from('avatars').createSignedUrl(path, 60),
        throwsA(isA<StorageException>()),
      );
    });
  });
}
