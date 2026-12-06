@Tags(['integration'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/expenses/data/datasources/expense_remote_data_source.dart';
import 'package:wheelwise/features/expenses/data/models/expense_details_model.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_category.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_details.dart';

import '../../../../helpers/supabase_test_user.dart';

/// Requires `supabase start` and the variables described in
/// `test/helpers/supabase_test_user.dart`.
void main() {
  final skip = LocalSupabase.skipReason;
  final bytes = Uint8List.fromList(List.filled(16, 1));
  final december = DateTime(2026, 12);

  Future<SupabaseClient> signedInUser() async {
    final client = await createSignedInTestUser();
    addTearDown(client.dispose);
    return client;
  }

  // Each vehicle needs its own plate (unique per user).
  var plates = 0;

  Future<String> addVehicle(SupabaseClient client) async {
    final row = await client
        .from('vehicles')
        .insert({
          'type': 'car',
          'make': 'Honda',
          'model': 'City',
          'year': 2021,
          'registration_no': 'ABC-${++plates}',
          'fuel_type': 'petrol',
          'odometer_km': 1000,
          'oil_interval_km': 3000,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  ExpenseDetailsModel payload(
    String vehicleId, {
    ExpenseCategory category = ExpenseCategory.other,
    double amount = 100,
    DateTime? date,
    int? odometerKm,
    String? note,
    String? receiptPath,
    bool writeReceiptPath = false,
  }) => ExpenseDetailsModel(
    ExpenseDetails(
      vehicleId: vehicleId,
      category: category,
      amount: amount,
      date: date ?? DateTime(2026, 12, 5),
      odometerKm: odometerKm,
      note: note,
    ),
    receiptPath: receiptPath,
    writeReceiptPath: writeReceiptPath,
  );

  group('ExpenseRemoteDataSourceImpl', skip: skip, () {
    test('adds and reads back every field and category', () async {
      final client = await signedInUser();
      final vehicleId = await addVehicle(client);
      final dataSource = ExpenseRemoteDataSourceImpl(client);

      for (final category in ExpenseCategory.values) {
        final added = await dataSource.addExpense(
          payload(
            vehicleId,
            category: category,
            amount: 1234.56,
            odometerKm: 1500,
            note: 'Note',
          ),
        );
        final read = await dataSource.getExpense(added.id);

        expect(read.vehicleId, vehicleId);
        expect(read.category, category);
        expect(read.amount, 1234.56);
        expect(read.date, DateTime(2026, 12, 5));
        expect(read.odometerKm, 1500);
        expect(read.note, 'Note');
        expect(read.receiptPath, isNull);
      }
    });

    test('a higher reading raises the vehicle odometer', () async {
      final client = await signedInUser();
      final vehicleId = await addVehicle(client);

      await ExpenseRemoteDataSourceImpl(client)
          .addExpense(payload(vehicleId, odometerKm: 2000));

      final row = await client
          .from('vehicles')
          .select('odometer_km')
          .eq('id', vehicleId)
          .single();
      expect(row['odometer_km'], 2000);
    });

    test('lists one vehicle and month only, newest first', () async {
      final client = await signedInUser();
      final vehicleId = await addVehicle(client);
      final otherVehicle = await addVehicle(client);
      final dataSource = ExpenseRemoteDataSourceImpl(client);
      Future<String> add(DateTime date, [String? vehicle]) async =>
          (await dataSource.addExpense(
            payload(vehicle ?? vehicleId, date: date),
          )).id;

      await add(DateTime(2026, 11, 30));
      final first = await add(DateTime(2026, 12, 1));
      final last = await add(DateTime(2026, 12, 31));
      final sameDayLater = await add(DateTime(2026, 12, 1));
      await add(DateTime(2027, 1, 1));
      await add(DateTime(2026, 12, 15), otherVehicle);

      final list = await dataSource.getExpenses(
        vehicleId: vehicleId,
        month: december,
      );

      expect(list.map((e) => e.id), [last, sameDayLater, first]);
    });

    test('updates, and clears optional fields', () async {
      final client = await signedInUser();
      final vehicleId = await addVehicle(client);
      final dataSource = ExpenseRemoteDataSourceImpl(client);
      final added = await dataSource.addExpense(
        payload(
          vehicleId,
          odometerKm: 1200,
          note: 'Old',
          receiptPath: 'x/1.jpg',
          writeReceiptPath: true,
        ),
      );

      final kept = await dataSource.updateExpense(
        added.id,
        payload(vehicleId, amount: 250),
      );
      final cleared = await dataSource.updateExpense(
        added.id,
        payload(vehicleId, writeReceiptPath: true),
      );

      expect(kept.amount, 250);
      expect(kept.odometerKm, isNull);
      expect(kept.note, isNull);
      expect(kept.receiptPath, 'x/1.jpg');
      expect(cleared.receiptPath, isNull);
    });

    test('deletes, then reports not found', () async {
      final client = await signedInUser();
      final vehicleId = await addVehicle(client);
      final dataSource = ExpenseRemoteDataSourceImpl(client);
      final added = await dataSource.addExpense(payload(vehicleId));

      await dataSource.deleteExpense(added.id);

      await expectLater(
        dataSource.getExpense(added.id),
        throwsA(isA<NotFoundException>()),
      );
      await expectLater(
        dataSource.deleteExpense(added.id),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('DB checks reject a zero amount', () async {
      final client = await signedInUser();
      final vehicleId = await addVehicle(client);

      await expectLater(
        ExpenseRemoteDataSourceImpl(client)
            .addExpense(payload(vehicleId, amount: 0)),
        throwsA(isA<ServerException>()),
      );
    });

    test('uploads, signs and deletes a receipt in the user folder', () async {
      final client = await signedInUser();
      final dataSource = ExpenseRemoteDataSourceImpl(client);

      final path = await dataSource.uploadReceipt(
        bytes: bytes,
        mimeType: 'image/png',
      );

      expect(path, startsWith('${client.auth.currentUser!.id}/'));
      expect(path, endsWith('.png'));
      expect(await dataSource.createReceiptUrl(path), contains('token='));
      expect(
        await client.storage.from('receipts').download(path),
        orderedEquals(bytes),
      );

      await dataSource.deleteReceipt(path);

      await expectLater(
        client.storage.from('receipts').download(path),
        throwsA(isA<StorageException>()),
      );
    });

    test('rejects signed-out writes', () async {
      final client = LocalSupabase.anonymousClient();
      addTearDown(client.dispose);
      final dataSource = ExpenseRemoteDataSourceImpl(client);

      await expectLater(
        dataSource.uploadReceipt(bytes: bytes, mimeType: 'image/jpeg'),
        throwsA(isA<AuthenticationException>()),
      );
      await expectLater(
        dataSource.addExpense(payload('00000000-0000-0000-0000-000000000000')),
        throwsA(isA<PermissionException>()),
      );
    });

    group('RLS', () {
      test("another user can't read, change or delete my expense", () async {
        final owner = await signedInUser();
        final other = await signedInUser();
        final vehicleId = await addVehicle(owner);
        final mine = ExpenseRemoteDataSourceImpl(owner);
        final theirs = ExpenseRemoteDataSourceImpl(other);
        final added = await mine.addExpense(payload(vehicleId));

        expect(
          await theirs.getExpenses(vehicleId: vehicleId, month: december),
          isEmpty,
        );
        await expectLater(
          theirs.getExpense(added.id),
          throwsA(isA<NotFoundException>()),
        );
        await expectLater(
          theirs.updateExpense(added.id, payload(vehicleId, amount: 1)),
          throwsA(isA<NotFoundException>()),
        );
        await expectLater(
          theirs.deleteExpense(added.id),
          throwsA(isA<NotFoundException>()),
        );
        expect((await mine.getExpense(added.id)).amount, 100);
      });

      test("an expense can't be attached to another user's vehicle", () async {
        final owner = await signedInUser();
        final other = await signedInUser();
        final vehicleId = await addVehicle(owner);

        await expectLater(
          ExpenseRemoteDataSourceImpl(other).addExpense(payload(vehicleId)),
          throwsA(isA<PermissionException>()),
        );
      });

      test("another user can't open my receipt", () async {
        final owner = await signedInUser();
        final other = await signedInUser();
        final path = await ExpenseRemoteDataSourceImpl(owner)
            .uploadReceipt(bytes: bytes, mimeType: 'image/jpeg');

        await expectLater(
          ExpenseRemoteDataSourceImpl(other).createReceiptUrl(path),
          throwsA(isA<AppException>()),
        );
      });
    });
  });
}
