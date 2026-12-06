import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_catalog.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/get_vehicle_catalog.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';

void main() {
  late MockVehicleCatalogRepository repository;
  late GetVehicleCatalog useCase;

  setUp(() {
    repository = MockVehicleCatalogRepository();
    useCase = GetVehicleCatalog(repository);
  });

  test('returns the catalog', () async {
    when(() => repository.getCatalog())
        .thenAnswer((_) async => const Success(testCatalog));

    expect(await useCase(const NoParams()), const Success(testCatalog));
  });

  test('returns the failure', () async {
    when(() => repository.getCatalog())
        .thenAnswer((_) async => const Err(CacheFailure()));

    expect(
      await useCase(const NoParams()),
      const Err<VehicleCatalog>(CacheFailure()),
    );
  });
}
