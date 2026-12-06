@Tags(['integration'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/vehicles/data/datasources/vehicle_remote_data_source.dart';
import 'package:wheelwise/features/vehicles/data/models/vehicle_details_model.dart';
import 'package:wheelwise/features/vehicles/data/models/vehicle_model.dart';
import 'package:wheelwise/features/vehicles/domain/entities/fuel_type.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_type.dart';

import '../../../../helpers/supabase_test_user.dart';

/// Requires `supabase start` and the variables described in
/// `test/helpers/supabase_test_user.dart`.
void main() {
  final skip = LocalSupabase.skipReason;

  // Each vehicle needs its own plate (unique per user) unless a test says so.
  var plates = 0;

  VehicleDetailsModel details({
    String? registrationNo,
    String make = 'Toyota',
    String model = 'Corolla',
    VehicleType type = VehicleType.car,
    FuelType fuelType = FuelType.petrol,
    int odometerKm = 10000,
    int oilIntervalKm = 3000,
    bool makeDefault = false,
  }) => VehicleDetailsModel(
    type: type,
    make: make,
    model: model,
    year: 2020,
    registrationNo: registrationNo ?? 'PLATE-${++plates}',
    fuelType: fuelType,
    odometerKm: odometerKm,
    oilIntervalKm: oilIntervalKm,
    makeDefault: makeDefault,
  );

  Future<(SupabaseClient, VehicleRemoteDataSourceImpl)> signedIn() async {
    final client = await createSignedInTestUser();
    addTearDown(client.dispose);
    return (client, VehicleRemoteDataSourceImpl(client));
  }

  Future<Map<String, bool>> defaults(VehicleRemoteDataSource source) async {
    final vehicles = await source.watchVehicles().first;
    return {for (final v in vehicles) v.id: v.isDefault};
  }

  group('VehicleRemoteDataSourceImpl', skip: skip, () {
    test('adds a vehicle with every field and reads it back', () async {
      final (_, source) = await signedIn();

      final added = await source.addVehicle(
        details(
          registrationNo: 'ABC-123',
          type: VehicleType.bike,
          make: 'Honda',
          model: 'CG 125',
          fuelType: FuelType.cng,
          odometerKm: 5400,
          oilIntervalKm: 1000,
        ),
      );

      expect(added.type, VehicleType.bike);
      expect(added.make, 'Honda');
      expect(added.model, 'CG 125');
      expect(added.year, 2020);
      expect(added.registrationNo, 'ABC-123');
      expect(added.fuelType, FuelType.cng);
      expect(added.odometerKm, 5400);
      expect(added.oilIntervalKm, 1000);
      expect(added.createdAt.isUtc, isTrue);

      final read = await source.getVehicle(added.id);
      expect(read.toJson(), added.toJson());
    });

    test('accepts every fuel type the app offers', () async {
      final (_, source) = await signedIn();

      for (final fuel in FuelType.values) {
        final added = await source.addVehicle(details(fuelType: fuel));
        expect(added.fuelType, fuel);
      }
    });

    test('the first vehicle becomes the default on its own', () async {
      final (_, source) = await signedIn();

      final first = await source.addVehicle(details());
      final second = await source.addVehicle(details(make: 'Suzuki'));

      expect(first.isDefault, isTrue);
      expect(second.isDefault, isFalse);
    });

    test('adding with "use as default" moves the default', () async {
      final (_, source) = await signedIn();
      final first = await source.addVehicle(details());

      final second = await source.addVehicle(details(makeDefault: true));

      expect(second.isDefault, isTrue);
      expect(await defaults(source), {first.id: false, second.id: true});
    });

    group('registration number', () {
      Future<void> expectDuplicate(Future<Object?> call) =>
          expectLater(call, throwsA(isA<DuplicateRegistrationException>()));

      test('rejects the same plate for the same user', () async {
        final (_, source) = await signedIn();
        await source.addVehicle(details(registrationNo: 'LEA-1234'));

        await expectDuplicate(
          source.addVehicle(details(registrationNo: 'LEA-1234')),
        );
      });

      test('rejects a differently formatted copy of the plate', () async {
        final (_, source) = await signedIn();
        await source.addVehicle(details(registrationNo: 'LEA-1234'));

        await expectDuplicate(
          source.addVehicle(details(registrationNo: 'lea 1234')),
        );
        await expectDuplicate(
          source.addVehicle(details(registrationNo: 'LEA1234')),
        );
      });

      test('rejects editing a vehicle to another one\'s plate', () async {
        final (_, source) = await signedIn();
        await source.addVehicle(details(registrationNo: 'LEA-1234'));
        final second = await source.addVehicle(
          details(registrationNo: 'KHI-9'),
        );

        await expectDuplicate(
          source.updateVehicle(second.id, details(registrationNo: 'lea1234')),
        );
      });

      test('saving without changing the plate works', () async {
        final (_, source) = await signedIn();
        final added = await source.addVehicle(
          details(registrationNo: 'LEA-1234'),
        );

        final updated = await source.updateVehicle(
          added.id,
          details(registrationNo: 'LEA-1234', odometerKm: 20000),
        );

        expect(updated.registrationNo, 'LEA-1234');
        expect(updated.odometerKm, 20000);
      });

      test('another user may use the same plate', () async {
        final (_, mine) = await signedIn();
        final (_, theirs) = await signedIn();
        await mine.addVehicle(details(registrationNo: 'LEA-1234'));

        final added = await theirs.addVehicle(
          details(registrationNo: 'LEA-1234'),
        );

        expect(added.registrationNo, 'LEA-1234');
      });

      test('deleting a vehicle frees its plate', () async {
        final (_, source) = await signedIn();
        final first = await source.addVehicle(
          details(registrationNo: 'LEA-1234'),
        );
        await source.deleteVehicle(first.id);

        final again = await source.addVehicle(
          details(registrationNo: 'LEA-1234'),
        );

        expect(again.registrationNo, 'LEA-1234');
      });
    });

    test('updates a vehicle', () async {
      final (_, source) = await signedIn();
      final added = await source.addVehicle(details());

      final updated = await source.updateVehicle(
        added.id,
        details(
          make: 'Suzuki',
          model: 'Alto',
          fuelType: FuelType.hybrid,
          odometerKm: 12000,
          oilIntervalKm: 5000,
        ),
      );

      expect(updated.id, added.id);
      expect(updated.make, 'Suzuki');
      expect(updated.model, 'Alto');
      expect(updated.fuelType, FuelType.hybrid);
      expect(updated.odometerKm, 12000);
      expect(updated.oilIntervalKm, 5000);
      // Saving without "use as default" leaves the default alone.
      expect(updated.isDefault, isTrue);
    });

    test('setDefaultVehicle moves the default', () async {
      final (_, source) = await signedIn();
      final first = await source.addVehicle(details());
      final second = await source.addVehicle(details(make: 'Suzuki'));

      await source.setDefaultVehicle(second.id);

      expect(await defaults(source), {first.id: false, second.id: true});
    });

    test(
      'deleting the default makes the newest remaining the default',
      () async {
        final (_, source) = await signedIn();
        final first = await source.addVehicle(details());
        final second = await source.addVehicle(details(make: 'Suzuki'));
        final third = await source.addVehicle(details(make: 'Honda'));

        await source.deleteVehicle(first.id);

        expect(await defaults(source), {second.id: false, third.id: true});
        await expectLater(
          source.getVehicle(first.id),
          throwsA(isA<NotFoundException>()),
        );
      },
    );

    test('watchVehicles lists the vehicles oldest first', () async {
      final (_, source) = await signedIn();
      final first = await source.addVehicle(details());
      final second = await source.addVehicle(details(make: 'Suzuki'));
      final third = await source.addVehicle(details(make: 'Honda'));

      final vehicles = await source.watchVehicles().first;

      expect(vehicles.map((v) => v.id), [first.id, second.id, third.id]);
    });

    test('watchVehicles emits an empty list for a new user', () async {
      final (_, source) = await signedIn();

      expect(await source.watchVehicles().first, isEmpty);
    });

    test('watchVehicles reports changes live (Realtime)', () async {
      final (_, source) = await signedIn();
      final first = await source.addVehicle(details());
      final emissions = StreamController<List<VehicleModel>>();
      final subscription = source.watchVehicles().listen(emissions.add);
      addTearDown(subscription.cancel);
      final events = StreamQueue(emissions.stream);

      expect((await events.next).map((v) => v.id), [first.id]);
      // Give the Realtime channel time to join before changing data.
      await Future<void>.delayed(const Duration(seconds: 5));

      final second = await source.addVehicle(details(make: 'Suzuki'));
      await events.waitFor((list) => list.any((v) => v.id == second.id));

      await source.setDefaultVehicle(second.id);
      await events.waitFor(
        (list) =>
            list.singleWhere((v) => v.id == second.id).isDefault &&
            !list.singleWhere((v) => v.id == first.id).isDefault,
      );

      await source.updateVehicle(second.id, details(odometerKm: 20000));
      await events.waitFor(
        (list) =>
            list.singleWhere((v) => v.id == second.id).odometerKm == 20000,
      );

      await source.deleteVehicle(second.id);
      final afterDelete = await events.waitFor(
        (list) => list.length == 1 && list.single.isDefault,
      );
      expect(afterDelete.single.id, first.id);
    }, timeout: const Timeout(Duration(minutes: 4)));

    test('watchVehicles returns no rows when signed out', () async {
      final client = LocalSupabase.anonymousClient();
      addTearDown(client.dispose);

      // Signed out, RLS returns no rows rather than an error.
      expect(
        await VehicleRemoteDataSourceImpl(client).watchVehicles().first,
        isEmpty,
      );
    });

    test('rejects values the database checks refuse', () async {
      final (_, source) = await signedIn();

      await expectLater(
        source.addVehicle(details(make: 'a' * 51)),
        throwsA(isA<ServerException>()),
      );
    });

    test('a signed-out client cannot add a vehicle', () async {
      final client = LocalSupabase.anonymousClient();
      addTearDown(client.dispose);

      await expectLater(
        VehicleRemoteDataSourceImpl(client).addVehicle(details()),
        throwsA(isA<AppException>()),
      );
    });

    group('RLS: another user', () {
      test('cannot read, update, delete or make default my vehicle', () async {
        final (_, mine) = await signedIn();
        final (_, theirs) = await signedIn();
        final vehicle = await mine.addVehicle(details());

        expect(await theirs.watchVehicles().first, isEmpty);
        await expectLater(
          theirs.getVehicle(vehicle.id),
          throwsA(isA<NotFoundException>()),
        );
        await expectLater(
          theirs.updateVehicle(vehicle.id, details(make: 'Hacked')),
          throwsA(isA<NotFoundException>()),
        );
        await expectLater(
          theirs.setDefaultVehicle(vehicle.id),
          throwsA(isA<NotFoundException>()),
        );
        await expectLater(
          theirs.deleteVehicle(vehicle.id),
          throwsA(isA<NotFoundException>()),
        );

        final unchanged = await mine.getVehicle(vehicle.id);
        expect(unchanged.toJson(), vehicle.toJson());
      });

      test('does not see my changes on their live stream', () async {
        final (_, mine) = await signedIn();
        final (_, theirs) = await signedIn();
        final emissions = <List<VehicleModel>>[];
        final subscription = theirs.watchVehicles().listen(emissions.add);
        addTearDown(subscription.cancel);
        await Future<void>.delayed(const Duration(seconds: 2));

        final vehicle = await mine.addVehicle(details());
        await mine.updateVehicle(vehicle.id, details(odometerKm: 11000));
        await mine.deleteVehicle(vehicle.id);
        await Future<void>.delayed(const Duration(seconds: 2));

        expect(emissions, isNotEmpty);
        expect(emissions.every((list) => list.isEmpty), isTrue);
      }, timeout: const Timeout(Duration(seconds: 30)));
    });
  });
}

/// Minimal queue over a stream, for waiting on Realtime emissions.
final class StreamQueue<T> {
  StreamQueue(Stream<T> stream) {
    stream.listen(_onData);
  }

  final _buffer = <T>[];
  Completer<void>? _waiting;

  void _onData(T value) {
    _buffer.add(value);
    _waiting?.complete();
    _waiting = null;
  }

  Future<T> get next async {
    while (_buffer.isEmpty) {
      await (_waiting = Completer<void>()).future;
    }
    return _buffer.removeAt(0);
  }

  /// Skips values until one matches [test], failing after [timeout].
  Future<T> waitFor(
    bool Function(T value) test, {
    Duration timeout = const Duration(seconds: 45),
  }) async {
    Future<T> find() async {
      while (true) {
        final value = await next;
        if (test(value)) return value;
      }
    }

    return find().timeout(timeout);
  }
}
