import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/delete_vehicle.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';

void main() {
  late MockVehicleRepository repository;
  late DeleteVehicle useCase;

  setUp(() {
    repository = MockVehicleRepository();
    useCase = DeleteVehicle(repository);
  });

  test('deletes the vehicle', () async {
    when(() => repository.deleteVehicle('v1'))
        .thenAnswer((_) async => const Success(null));

    expect(
      await useCase(const DeleteVehicleParams('v1')),
      isA<Success<void>>(),
    );
    verify(() => repository.deleteVehicle('v1')).called(1);
  });

  test('returns the failure', () async {
    when(() => repository.deleteVehicle('v1'))
        .thenAnswer((_) async => const Err(PermissionFailure()));

    expect(
      await useCase(const DeleteVehicleParams('v1')),
      const Err<void>(PermissionFailure()),
    );
  });
}
