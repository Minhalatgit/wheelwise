import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/watch_vehicles.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';

void main() {
  test('passes the repository stream through', () {
    final repository = MockVehicleRepository();
    when(repository.watchVehicles).thenAnswer(
      (_) => Stream.fromIterable(<Result<List<Vehicle>>>[
        Success([corolla, honda]),
        const Err(NetworkFailure()),
      ]),
    );

    expect(
      WatchVehicles(repository)(const NoParams()),
      emitsInOrder([
        Success([corolla, honda]),
        const Err<List<Vehicle>>(NetworkFailure()),
        emitsDone,
      ]),
    );
  });
}
