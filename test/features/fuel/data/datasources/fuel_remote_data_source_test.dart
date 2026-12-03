@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/fuel/data/datasources/fuel_remote_data_source.dart';
import 'package:wheelwise/features/fuel/data/models/fuel_entry_details_model.dart';

import '../../../../helpers/supabase_test_user.dart';

/// Requires `supabase start` and the variables described in
/// `test/helpers/supabase_test_user.dart`.
void main() {
  final skip = LocalSupabase.skipReason;

  FuelEntryDetailsModel details(
    String vehicleId, {
    DateTime? date,
    int odometerKm = 10500,
    bool isFullTank = true,
    String? station = 'Shell Clifton',
  }) => FuelEntryDetailsModel(
    vehicleId: vehicleId,
    date: date ?? DateTime(2026, 12, 3),
    odometerKm: odometerKm,
    litres: 32.25,
    pricePerLitre: 285.5,
    totalAmount: 9207.38,
    isFullTank: isFullTank,
    station: station,
  );

  /// A fresh user with one vehicle at 10,000 km.
  Future<(SupabaseClient, FuelRemoteDataSourceImpl, String)> signedIn() async {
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
    return (client, FuelRemoteDataSourceImpl(client), vehicle['id'] as String);
  }

  Future<int> odometer(SupabaseClient client, String vehicleId) async {
    final row = await client
        .from('vehicles')
        .select('odometer_km')
        .eq('id', vehicleId)
        .single();
    return row['odometer_km'] as int;
  }

  final end = DateTime(2027);

  group('FuelRemoteDataSourceImpl', skip: skip, () {
    test('adds an entry with every field and reads it back', () async {
      final (client, source, vehicleId) = await signedIn();

      final added = await source.addEntry(
        details(vehicleId, isFullTank: false),
      );

      expect(added.vehicleId, vehicleId);
      expect(added.date, DateTime(2026, 12, 3));
      expect(added.odometerKm, 10500);
      expect(added.litres, 32.25);
      expect(added.pricePerLitre, 285.5);
      expect(added.totalAmount, 9207.38);
      expect(added.isFullTank, isFalse);
      expect(added.station, 'Shell Clifton');
      expect((await source.getEntry(added.id)).toJson(), added.toJson());
      expect(await odometer(client, vehicleId), 10500);
    });

    test('lists entries before a date, newest first', () async {
      final (_, source, vehicleId) = await signedIn();
      Future<String> add(DateTime date, int km) async => (await source.addEntry(
        details(vehicleId, date: date, odometerKm: km, station: null),
      )).id;
      final november = await add(DateTime(2026, 11, 30), 10100);
      final early = await add(DateTime(2026, 12, 1), 10200);
      final later = await add(DateTime(2026, 12, 1), 10300);
      await add(DateTime(2027), 10400);

      final entries = await source.getEntries(vehicleId, before: end);

      expect([for (final e in entries) e.id], [later, early, november]);
      expect(entries.first.station, isNull);
      expect(
        await source.getEntries(vehicleId, before: DateTime(2026, 11, 30)),
        isEmpty,
      );
    });

    test('updates and deletes an entry', () async {
      final (client, source, vehicleId) = await signedIn();
      final added = await source.addEntry(details(vehicleId));

      final updated = await source.updateEntry(
        added.id,
        details(vehicleId, odometerKm: 10900, station: null),
      );
      expect(updated.id, added.id);
      expect(updated.odometerKm, 10900);
      expect(updated.station, isNull);
      expect(await odometer(client, vehicleId), 10900);

      await source.deleteEntry(added.id);
      expect(await source.getEntries(vehicleId, before: end), isEmpty);
      await expectLater(
        source.getEntry(added.id),
        throwsA(isA<NotFoundException>()),
      );
      await expectLater(
        source.deleteEntry(added.id),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('a value the database rejects is a ServerException', () async {
      final (_, source, vehicleId) = await signedIn();

      await expectLater(
        source.addEntry(details(vehicleId, station: 'x' * 81)),
        throwsA(isA<ServerException>()),
      );
    });

    test("another user can't read, change or add to my entries", () async {
      final (_, mine, vehicleId) = await signedIn();
      final added = await mine.addEntry(details(vehicleId));
      final (_, theirs, theirVehicleId) = await signedIn();

      expect(await theirs.getEntries(vehicleId, before: end), isEmpty);
      await expectLater(
        theirs.getEntry(added.id),
        throwsA(isA<NotFoundException>()),
      );
      await expectLater(
        theirs.updateEntry(added.id, details(theirVehicleId)),
        throwsA(isA<NotFoundException>()),
      );
      await expectLater(
        theirs.deleteEntry(added.id),
        throwsA(isA<NotFoundException>()),
      );
      await expectLater(
        theirs.addEntry(details(vehicleId)),
        throwsA(isA<PermissionException>()),
      );
      expect((await mine.getEntry(added.id)).toJson(), added.toJson());
    });
  });
}
