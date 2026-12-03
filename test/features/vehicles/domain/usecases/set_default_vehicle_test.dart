import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/set_default_vehicle.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';

void main() {
  late MockVehicleRepository repository;
  late SetDefaultVehicle useCase;

  setUp(() {
    repository = MockVehicleRepository();
    useCase = SetDefaultVehicle(repository);
  });

  test('makes the vehicle the default', () async {
    when(() => repository.setDefaultVehicle('v2'))
        .thenAnswer((_) async => const Success(null));

    expect(
      await useCase(const SetDefaultVehicleParams('v2')),
      isA<Success<void>>(),
    );
    verify(() => repository.setDefaultVehicle('v2')).called(1);
  });

  test('returns the failure', () async {
    when(() => repository.setDefaultVehicle('v2'))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(
      await useCase(const SetDefaultVehicleParams('v2')),
      const Err<void>(NetworkFailure()),
    );
  });
}
