import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_selection.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/watch_vehicle_selection.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';

void main() {
  late MockVehicleRepository repository;

  setUp(() => repository = MockVehicleRepository());

  Stream<Result<VehicleSelection>> watch(
    List<Result<List<Vehicle>>> values, {
    String? vehicleId,
  }) {
    when(repository.watchVehicles)
        .thenAnswer((_) => Stream.fromIterable(values));
    return WatchVehicleSelection(repository)(
      WatchVehicleSelectionParams(vehicleId: vehicleId),
    );
  }

  test('selects the default vehicle when none is asked for', () {
    expect(
      watch([
        Success([corolla, honda]),
      ]),
      emitsInOrder([
        Success(selectionOf(corolla, vehicles: [corolla, honda])),
        emitsDone,
      ]),
    );
  });

  test('selects the vehicle asked for, with all vehicles', () {
    expect(
      watch([
        Success([corolla, honda]),
      ], vehicleId: honda.id),
      emitsInOrder([
        Success(selectionOf(honda, vehicles: [corolla, honda])),
        emitsDone,
      ]),
    );
  });

  test('falls back to the default vehicle when the asked one is gone', () {
    expect(
      watch([
        Success([corolla]),
      ], vehicleId: honda.id),
      emitsInOrder([Success(selectionOf(corolla)), emitsDone]),
    );
  });

  test('selects nothing when there are no vehicles', () {
    expect(
      watch([const Success([])]),
      emitsInOrder([Success(selectionOf(null)), emitsDone]),
    );
  });

  test(
    'skips the moment between clearing the old and setting the new default',
    () {
      final hondaDefault = honda.copyWithDefault(true);
      expect(
        watch([
          Success([corolla, honda]),
          Success([corolla.copyWithDefault(false), honda]),
          Success([corolla.copyWithDefault(false), hondaDefault]),
        ]),
        emitsInOrder([
          Success(selectionOf(corolla, vehicles: [corolla, honda])),
          Success(
            selectionOf(
              hondaDefault,
              vehicles: [corolla.copyWithDefault(false), hondaDefault],
            ),
          ),
          emitsDone,
        ]),
      );
    },
  );

  test('skips repeats of the same selection', () {
    expect(
      watch([
        Success([corolla]),
        Success([corolla]),
      ]),
      emitsInOrder([Success(selectionOf(corolla)), emitsDone]),
    );
  });

  test('passes failures on', () {
    expect(
      watch([const Err(NetworkFailure())]),
      emitsInOrder([const Err<VehicleSelection>(NetworkFailure()), emitsDone]),
    );
  });
}
