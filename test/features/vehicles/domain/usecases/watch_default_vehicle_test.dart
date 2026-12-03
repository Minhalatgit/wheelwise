import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/watch_default_vehicle.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';

void main() {
  late MockVehicleRepository repository;

  setUp(() => repository = MockVehicleRepository());

  Stream<Result<Vehicle?>> watch(List<Result<List<Vehicle>>> values) {
    when(repository.watchVehicles)
        .thenAnswer((_) => Stream.fromIterable(values));
    return WatchDefaultVehicle(repository)(const NoParams());
  }

  test('emits the vehicle marked default', () {
    expect(
      watch([
        Success([corolla, honda]),
      ]),
      emitsInOrder([Success<Vehicle?>(corolla), emitsDone]),
    );
  });

  test('emits null when there are no vehicles', () {
    expect(
      watch([const Success([])]),
      emitsInOrder([const Success<Vehicle?>(null), emitsDone]),
    );
  });

  test(
    'skips the moment between clearing the old and setting the new default',
    () {
      final hondaDefault = honda.copyWithDefault(true);
      expect(
        watch([
          Success([corolla, honda]),
          // Realtime: the old default is cleared first...
          Success([corolla.copyWithDefault(false), honda]),
          // ...then the new one is set.
          Success([corolla.copyWithDefault(false), hondaDefault]),
        ]),
        emitsInOrder([
          Success<Vehicle?>(corolla),
          Success<Vehicle?>(hondaDefault),
          emitsDone,
        ]),
      );
    },
  );

  test('skips repeats of the same default vehicle', () {
    final hondaEdited = Vehicle(
      id: honda.id,
      type: honda.type,
      make: 'Honda',
      model: 'CD 70',
      year: honda.year,
      registrationNo: honda.registrationNo,
      fuelType: honda.fuelType,
      odometerKm: honda.odometerKm,
      oilIntervalKm: honda.oilIntervalKm,
      isDefault: false,
      createdAt: honda.createdAt,
    );
    expect(
      watch([
        Success([corolla, honda]),
        // Another vehicle changed; the default vehicle didn't.
        Success([corolla, hondaEdited]),
      ]),
      emitsInOrder([Success<Vehicle?>(corolla), emitsDone]),
    );
  });

  test('emits a changed default vehicle, e.g. a higher odometer', () {
    final driven = corolla.copyWithOdometer(corolla.odometerKm + 120);
    expect(
      watch([
        Success([corolla]),
        Success([driven]),
      ]),
      emitsInOrder([
        Success<Vehicle?>(corolla),
        Success<Vehicle?>(driven),
        emitsDone,
      ]),
    );
  });

  test('passes failures through', () {
    expect(
      watch([
        const Err(NetworkFailure()),
        Success([corolla]),
      ]),
      emitsInOrder([
        const Err<Vehicle?>(NetworkFailure()),
        Success<Vehicle?>(corolla),
        emitsDone,
      ]),
    );
  });
}
