import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_catalog.dart';
import 'package:wheelwise/features/vehicles/presentation/bloc/vehicle_catalog_bloc.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';

void main() {
  late MockGetVehicleCatalog getVehicleCatalog;

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() => getVehicleCatalog = MockGetVehicleCatalog());

  test('initial state is VehicleCatalogInitial', () {
    expect(
      VehicleCatalogBloc(getVehicleCatalog: getVehicleCatalog).state,
      const VehicleCatalogInitial(),
    );
  });

  blocTest<VehicleCatalogBloc, VehicleCatalogState>(
    'emits the catalog on success',
    setUp: () =>
        when(() => getVehicleCatalog(any()))
            .thenAnswer((_) async => const Success(testCatalog)),
    build: () => VehicleCatalogBloc(getVehicleCatalog: getVehicleCatalog),
    act: (bloc) => bloc.add(const VehicleCatalogRequested()),
    expect: () => const [VehicleCatalogLoadSuccess(testCatalog)],
  );

  blocTest<VehicleCatalogBloc, VehicleCatalogState>(
    'emits a failure when loading fails',
    setUp: () =>
        when(() => getVehicleCatalog(any()))
            .thenAnswer((_) async => const Err<VehicleCatalog>(CacheFailure())),
    build: () => VehicleCatalogBloc(getVehicleCatalog: getVehicleCatalog),
    act: (bloc) => bloc.add(const VehicleCatalogRequested()),
    expect: () => const [VehicleCatalogLoadFailure()],
  );
}
