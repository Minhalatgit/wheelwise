import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/delete_vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/set_default_vehicle.dart';
import 'package:wheelwise/features/vehicles/presentation/bloc/vehicles_bloc.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';

void main() {
  late MockWatchVehicles watchVehicles;
  late MockDeleteVehicle deleteVehicle;
  late MockSetDefaultVehicle setDefaultVehicle;

  final vehicles = [corolla, honda];

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const DeleteVehicleParams(''));
    registerFallbackValue(const SetDefaultVehicleParams(''));
  });

  setUp(() {
    watchVehicles = MockWatchVehicles();
    deleteVehicle = MockDeleteVehicle();
    setDefaultVehicle = MockSetDefaultVehicle();
  });

  VehiclesBloc buildBloc() => VehiclesBloc(
    watchVehicles: watchVehicles,
    deleteVehicle: deleteVehicle,
    setDefaultVehicle: setDefaultVehicle,
  );

  void stubWatch(List<Result<List<Vehicle>>> values) =>
      when(() => watchVehicles(any()))
          .thenAnswer((_) => Stream.fromIterable(values));

  test('initial state is VehiclesInitial', () {
    expect(buildBloc().state, const VehiclesInitial());
  });

  group('VehiclesRequested', () {
    blocTest<VehiclesBloc, VehiclesState>(
      'emits in progress, then every list from the stream',
      setUp: () => stubWatch([
        Success(vehicles),
        Success([corolla]),
      ]),
      build: buildBloc,
      act: (bloc) => bloc.add(const VehiclesRequested()),
      expect: () => [
        const VehiclesLoadInProgress(),
        VehiclesLoadSuccess(vehicles),
        VehiclesLoadSuccess([corolla]),
      ],
    );

    blocTest<VehiclesBloc, VehiclesState>(
      'emits an empty list when there are no vehicles',
      setUp: () => stubWatch([const Success([])]),
      build: buildBloc,
      act: (bloc) => bloc.add(const VehiclesRequested()),
      expect: () => const [VehiclesLoadInProgress(), VehiclesLoadSuccess([])],
    );

    blocTest<VehiclesBloc, VehiclesState>(
      'emits a load failure when nothing is shown yet',
      setUp: () => stubWatch([const Err(NetworkFailure())]),
      build: buildBloc,
      act: (bloc) => bloc.add(const VehiclesRequested()),
      expect: () => const [
        VehiclesLoadInProgress(),
        VehiclesLoadFailure(NetworkFailure()),
      ],
    );

    blocTest<VehiclesBloc, VehiclesState>(
      'keeps the list when the live stream fails later, then recovers',
      setUp: () => stubWatch([
        Success(vehicles),
        const Err(NetworkFailure()),
        Success([corolla]),
      ]),
      build: buildBloc,
      act: (bloc) => bloc.add(const VehiclesRequested()),
      expect: () => [
        const VehiclesLoadInProgress(),
        VehiclesLoadSuccess(vehicles),
        VehiclesActionFailure(
          vehicles: vehicles,
          failure: const NetworkFailure(),
        ),
        VehiclesLoadSuccess([corolla]),
      ],
    );

    blocTest<VehiclesBloc, VehiclesState>(
      'Retry after a failure subscribes again',
      setUp: () => stubWatch([Success(vehicles)]),
      build: buildBloc,
      seed: () => const VehiclesLoadFailure(ServerFailure()),
      act: (bloc) => bloc.add(const VehiclesRequested()),
      expect: () => [
        const VehiclesLoadInProgress(),
        VehiclesLoadSuccess(vehicles),
      ],
      verify: (_) => verify(() => watchVehicles(const NoParams())).called(1),
    );
  });

  group('VehiclesRefreshed', () {
    blocTest<VehiclesBloc, VehiclesState>(
      'keeps the list on screen while it reloads',
      setUp: () => stubWatch([
        Success([corolla]),
      ]),
      build: buildBloc,
      seed: () => VehiclesLoadSuccess(vehicles),
      act: (bloc) => bloc.add(const VehiclesRefreshed()),
      expect: () => [
        VehiclesLoadSuccess([corolla]),
      ],
    );

    blocTest<VehiclesBloc, VehiclesState>(
      'a failed refresh keeps the list and reports the failure',
      setUp: () => stubWatch([const Err(NetworkFailure())]),
      build: buildBloc,
      seed: () => VehiclesLoadSuccess(vehicles),
      act: (bloc) => bloc.add(const VehiclesRefreshed()),
      expect: () => [
        VehiclesActionFailure(
          vehicles: vehicles,
          failure: const NetworkFailure(),
        ),
      ],
    );

    blocTest<VehiclesBloc, VehiclesState>(
      'shows progress when nothing was loaded yet',
      setUp: () => stubWatch([Success(vehicles)]),
      build: buildBloc,
      act: (bloc) => bloc.add(const VehiclesRefreshed()),
      expect: () => [
        const VehiclesLoadInProgress(),
        VehiclesLoadSuccess(vehicles),
      ],
    );

    test('replaces the running subscription', () async {
      final first = StreamController<Result<List<Vehicle>>>();
      final second = StreamController<Result<List<Vehicle>>>();
      final streams = [first.stream, second.stream];
      when(() => watchVehicles(any())).thenAnswer((_) => streams.removeAt(0));
      final bloc = buildBloc()..add(const VehiclesRequested());
      await pumpEventQueue();
      first.add(Success(vehicles));
      await pumpEventQueue();

      bloc.add(const VehiclesRefreshed());
      await pumpEventQueue();

      expect(first.hasListener, isFalse);
      expect(second.hasListener, isTrue);
      await bloc.close();
      await first.close();
      await second.close();
    });
  });

  group('DefaultVehicleSelected', () {
    blocTest<VehiclesBloc, VehiclesState>(
      'sets the default and reports success',
      setUp: () =>
          when(() => setDefaultVehicle(any()))
              .thenAnswer((_) async => const Success(null)),
      build: buildBloc,
      seed: () => VehiclesLoadSuccess(vehicles),
      act: (bloc) => bloc.add(DefaultVehicleSelected(honda)),
      expect: () => [
        DefaultVehicleChangeSuccess(vehicles: vehicles, vehicle: honda),
      ],
      verify: (_) =>
          verify(() => setDefaultVehicle(const SetDefaultVehicleParams('v2')))
              .called(1),
    );

    blocTest<VehiclesBloc, VehiclesState>(
      'reports a failure and keeps the list',
      setUp: () =>
          when(() => setDefaultVehicle(any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: buildBloc,
      seed: () => VehiclesLoadSuccess(vehicles),
      act: (bloc) => bloc.add(DefaultVehicleSelected(honda)),
      expect: () => [
        VehiclesActionFailure(
          vehicles: vehicles,
          failure: const NetworkFailure(),
        ),
      ],
    );

    blocTest<VehiclesBloc, VehiclesState>(
      'does nothing for the vehicle that is already the default',
      build: buildBloc,
      seed: () => VehiclesLoadSuccess(vehicles),
      act: (bloc) => bloc.add(DefaultVehicleSelected(corolla)),
      expect: () => const <VehiclesState>[],
      verify: (_) => verifyNever(() => setDefaultVehicle(any())),
    );
  });

  group('VehicleDeleted', () {
    blocTest<VehiclesBloc, VehiclesState>(
      'deletes the vehicle and reports success',
      setUp: () =>
          when(() => deleteVehicle(any()))
              .thenAnswer((_) async => const Success(null)),
      build: buildBloc,
      seed: () => VehiclesLoadSuccess(vehicles),
      act: (bloc) => bloc.add(VehicleDeleted(honda)),
      expect: () => [VehicleDeleteSuccess(vehicles: vehicles)],
      verify: (_) =>
          verify(() => deleteVehicle(const DeleteVehicleParams('v2')))
              .called(1),
    );

    blocTest<VehiclesBloc, VehiclesState>(
      'reports a failure and keeps the list',
      setUp: () =>
          when(() => deleteVehicle(any()))
              .thenAnswer((_) async => const Err(PermissionFailure())),
      build: buildBloc,
      seed: () => VehiclesLoadSuccess(vehicles),
      act: (bloc) => bloc.add(VehicleDeleted(honda)),
      expect: () => [
        VehiclesActionFailure(
          vehicles: vehicles,
          failure: const PermissionFailure(),
        ),
      ],
    );

    blocTest<VehiclesBloc, VehiclesState>(
      'ignores a second delete while the first is running',
      setUp: () => when(() => deleteVehicle(any())).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return const Success(null);
      }),
      build: buildBloc,
      seed: () => VehiclesLoadSuccess(vehicles),
      act: (bloc) => bloc
        ..add(VehicleDeleted(honda))
        ..add(VehicleDeleted(honda)),
      wait: const Duration(milliseconds: 30),
      expect: () => [VehicleDeleteSuccess(vehicles: vehicles)],
      verify: (_) => verify(() => deleteVehicle(any())).called(1),
    );
  });
}
