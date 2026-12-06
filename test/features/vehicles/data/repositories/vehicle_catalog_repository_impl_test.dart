import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/vehicles/data/repositories/vehicle_catalog_repository_impl.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_type.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';

void main() {
  late MockVehicleCatalogLocalDataSource dataSource;
  late VehicleCatalogRepositoryImpl repository;

  setUp(() {
    dataSource = MockVehicleCatalogLocalDataSource();
    repository = VehicleCatalogRepositoryImpl(dataSource);
  });

  test('maps the raw catalog to the entity', () async {
    when(() => dataSource.getCatalog()).thenReturn({
      'car': {
        'Toyota': ['Corolla', 'Yaris'],
      },
      'bike': {
        'Honda': ['CD 70'],
      },
    });

    final result = await repository.getCatalog();

    final catalog = (result as Success).data;
    expect(catalog.makes(VehicleType.car), ['Toyota']);
    expect(catalog.models(VehicleType.car, 'Toyota'), ['Corolla', 'Yaris']);
    expect(catalog.makes(VehicleType.bike), ['Honda']);
    expect(catalog.models(VehicleType.bike, 'Suzuki'), isEmpty);
  });

  test('a missing type has no makes', () async {
    when(() => dataSource.getCatalog()).thenReturn({});

    final result = await repository.getCatalog();

    expect((result as Success).data.makes(VehicleType.car), isEmpty);
  });

  test('CacheException becomes CacheFailure', () async {
    when(() => dataSource.getCatalog()).thenThrow(const CacheException('x'));

    expect(await repository.getCatalog(), isA<Err>());
    expect(
      ((await repository.getCatalog()) as Err).failure,
      const CacheFailure('x'),
    );
  });

  test('anything else becomes UnexpectedFailure', () async {
    when(() => dataSource.getCatalog()).thenThrow(StateError('boom'));

    final result = await repository.getCatalog();

    expect((result as Err).failure, isA<UnexpectedFailure>());
  });
}
