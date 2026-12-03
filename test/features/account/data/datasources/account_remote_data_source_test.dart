@Tags(['integration'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/account/data/datasources/account_remote_data_source.dart';

import '../../../../helpers/supabase_test_user.dart';

/// Requires `supabase start`, the `delete-account` Edge Function being served
/// (`supabase functions serve delete-account`), and the variables described
/// in `test/helpers/supabase_test_user.dart`.
void main() {
  final skip = LocalSupabase.skipReason;
  final bytes = Uint8List.fromList(List.filled(16, 1));
  const buckets = ['avatars', 'receipts', 'support-attachments'];

  late SupabaseClient admin;

  setUpAll(() {
    if (skip != null) return;
    // Test-only service-role client, to look past RLS after the deletion.
    admin = SupabaseClient(
      LocalSupabase.url,
      LocalSupabase.secretKey!,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });

  tearDownAll(() async {
    if (skip == null) await admin.dispose();
  });

  Future<SupabaseClient> signedInUser() async {
    final client = await createSignedInTestUser();
    addTearDown(client.dispose);
    return client;
  }

  /// Gives the user two vehicles, a fuel entry, an expense, an oil change
  /// (with its linked expense), a support ticket and a file in every bucket.
  Future<void> addData(SupabaseClient client) async {
    final uid = client.auth.currentUser!.id;
    final vehicle = await client
        .from('vehicles')
        .insert({
          'type': 'car',
          'make': 'Toyota',
          'model': 'Corolla',
          'year': 2020,
          'registration_no': 'ABC-123',
          'fuel_type': 'petrol',
          'odometer_km': 1000,
          'oil_interval_km': 3000,
        })
        .select('id')
        .single();
    final vehicleId = vehicle['id'] as String;
    await client.from('fuel_entries').insert({
      'vehicle_id': vehicleId,
      'date': '2026-12-01',
      'odometer_km': 1100,
      'litres': 30,
      'price_per_litre': 280,
      'total_amount': 8400,
      'is_full_tank': true,
    });
    await client.from('expenses').insert({
      'vehicle_id': vehicleId,
      'category': 'parking',
      'amount': 100,
      'date': '2026-12-01',
    });
    await client.rpc(
      'log_oil_change',
      params: {
        'p_vehicle_id': vehicleId,
        'p_date': '2026-12-02',
        'p_odometer_km': 1200,
        'p_oil_description': 'Shell 10W-40',
        'p_cost': 4500,
      },
    );
    await client.from('vehicles').insert({
      'type': 'bike',
      'make': 'Honda',
      'model': 'CD 70',
      'year': 2022,
      'registration_no': 'KHI-1',
      'fuel_type': 'petrol',
      'oil_interval_km': 1000,
    });
    await client.from('support_tickets').insert({
      'topic': 'account',
      'message': 'Bye',
    });
    for (final bucket in buckets) {
      await client.storage
          .from(bucket)
          .uploadBinary(
            '$uid/file.jpg',
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
    }
  }

  Future<int> rowCount(String table, String column, String uid) async {
    final rows = await admin.from(table).select('id').eq(column, uid);
    return rows.length;
  }

  group('AccountRemoteDataSourceImpl', skip: skip, () {
    test(
      'deletes the user, their rows and files, and signs out locally',
      () async {
        final client = await signedInUser();
        final uid = client.auth.currentUser!.id;
        await addData(client);
        expect(await rowCount('vehicles', 'user_id', uid), 2);
        final signedOut = client.auth.onAuthStateChange
            .where((state) => state.event == AuthChangeEvent.signedOut)
            .first
            .timeout(const Duration(seconds: 10));

        await AccountRemoteDataSourceImpl(client).deleteAccount();

        await signedOut;
        expect(client.auth.currentSession, isNull);
        await expectLater(
          admin.auth.admin.getUserById(uid),
          throwsA(isA<AuthException>()),
        );
        expect(await rowCount('profiles', 'id', uid), 0);
        for (final table in [
          'vehicles',
          'fuel_entries',
          'expenses',
          'oil_changes',
          'support_tickets',
          'notifications',
        ]) {
          expect(await rowCount(table, 'user_id', uid), 0, reason: table);
        }
        for (final bucket in buckets) {
          expect(
            await admin.storage.from(bucket).list(path: uid),
            isEmpty,
            reason: bucket,
          );
        }
      },
    );

    test("leaves other users' data alone", () async {
      final doomed = await signedInUser();
      final other = await signedInUser();
      final otherId = other.auth.currentUser!.id;
      await addData(other);

      await AccountRemoteDataSourceImpl(doomed).deleteAccount();

      expect(await rowCount('profiles', 'id', otherId), 1);
      expect(await rowCount('vehicles', 'user_id', otherId), 2);
      for (final bucket in buckets) {
        expect(
          await admin.storage.from(bucket).list(path: otherId),
          hasLength(1),
          reason: bucket,
        );
      }
    });

    test('signed out → AuthenticationException', () async {
      final client = LocalSupabase.anonymousClient();
      addTearDown(client.dispose);

      await expectLater(
        AccountRemoteDataSourceImpl(client).deleteAccount(),
        throwsA(isA<AuthenticationException>()),
      );
    });
  });
}
