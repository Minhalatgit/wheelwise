import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/get_vehicle.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';

void main() {
  late MockVehicleRepository repository;
  late GetVehicle useCase;

  setUp(() {
    repository = MockVehicleRepository();
    useCase = GetVehicle(repository);
  });

  test('returns the vehicle', () async {
    when(() => repository.getVehicle('v1'))
        .thenAnswer((_) async => Success(corolla));

    expect(await useCase(const GetVehicleParams('v1')), Success(corolla));
  });

  test('returns the failure', () async {
    when(() => repository.getVehicle('v1'))
        .thenAnswer((_) async => const Err(NotFoundFailure()));

    expect(
      await useCase(const GetVehicleParams('v1')),
      const Err<Vehicle>(NotFoundFailure()),
    );
  });
}
