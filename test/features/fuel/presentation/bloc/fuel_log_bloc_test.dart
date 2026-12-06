import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/watch_vehicle_selection.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/fuel/domain/usecases/get_fuel_month_summary.dart';
import 'package:wheelwise/features/fuel/presentation/bloc/fuel_log_bloc.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_selection.dart';

import '../../../../helpers/mocks/fuel_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart' show honda, selectionOf;
import '../../fuel_test_data.dart';

void main() {
  late MockWatchVehicleSelection watch;
  late MockGetFuelMonthSummary getSummary;

  final november = DateTime(2026, 11);
  final decemberParams = GetFuelMonthSummaryParams(
    vehicleId: 'v1',
    month: december,
  );
  final novemberParams = GetFuelMonthSummaryParams(
    vehicleId: 'v1',
    month: november,
  );

  void vehicleIs(Result<VehicleSelection> result) =>
      when(() => watch(any())).thenAnswer((_) => Stream.value(result));

  setUpAll(() {
    registerFallbackValue(const WatchVehicleSelectionParams());
    registerFallbackValue(decemberParams);
  });

  setUp(() {
    watch = MockWatchVehicleSelection();
    getSummary = MockGetFuelMonthSummary();
    vehicleIs(Success(selectionOf(testVehicle)));
    when(() => getSummary(decemberParams))
        .thenAnswer((_) async => Success(fuelSummary()));
  });

  FuelLogBloc build() => FuelLogBloc(
    watchVehicleSelection: watch,
    getFuelMonthSummary: getSummary,
    clock: () => today,
  );

  FuelLogLoadSuccess loaded() => FuelLogLoadSuccess(
    vehicle: testVehicle,
    vehicles: [testVehicle],
    summary: fuelSummary(),
  );

  test('starts on the current month', () {
    expect(build().state, FuelLogInitial(december));
  });

  blocTest<FuelLogBloc, FuelLogState>(
    'loads the default vehicle month',
    build: build,
    act: (bloc) => bloc.add(const FuelLogRequested()),
    expect: () => [FuelLogLoadInProgress(december), loaded()],
    verify: (_) => verify(() => getSummary(decemberParams)).called(1),
  );

  blocTest<FuelLogBloc, FuelLogState>(
    'reports that there is no vehicle',
    setUp: () => vehicleIs(Success(selectionOf(null))),
    build: build,
    act: (bloc) => bloc.add(const FuelLogRequested()),
    expect: () => [FuelLogLoadInProgress(december), FuelLogNoVehicle(december)],
    verify: (_) => verifyNever(() => getSummary(any())),
  );

  blocTest<FuelLogBloc, FuelLogState>(
    'fails when the vehicle fails to load',
    setUp: () => vehicleIs(const Err(NetworkFailure())),
    build: build,
    act: (bloc) => bloc.add(const FuelLogRequested()),
    expect: () => [
      FuelLogLoadInProgress(december),
      FuelLogLoadFailure(december, const NetworkFailure()),
    ],
  );

  blocTest<FuelLogBloc, FuelLogState>(
    'fails when the month fails to load',
    setUp: () =>
        when(() => getSummary(decemberParams))
            .thenAnswer((_) async => const Err(ServerFailure())),
    build: build,
    act: (bloc) => bloc.add(const FuelLogRequested()),
    expect: () => [
      FuelLogLoadInProgress(december),
      FuelLogLoadFailure(december, const ServerFailure()),
    ],
  );

  blocTest<FuelLogBloc, FuelLogState>(
    'a failed refresh keeps the shown data',
    setUp: () =>
        when(() => getSummary(decemberParams))
            .thenAnswer((_) async => const Err(NetworkFailure())),
    build: build,
    seed: loaded,
    act: (bloc) => bloc.add(const FuelLogRefreshed()),
    expect: () => [
      FuelLogRefreshFailure(
        vehicle: testVehicle,
        vehicles: [testVehicle],
        summary: fuelSummary(),
        failure: const NetworkFailure(),
      ),
    ],
  );

  blocTest<FuelLogBloc, FuelLogState>(
    'a successful refresh replaces the data without a spinner',
    setUp: () =>
        when(() => getSummary(decemberParams))
            .thenAnswer((_) async => Success(fuelSummary(average: 13))),
    build: build,
    seed: loaded,
    act: (bloc) => bloc.add(const FuelLogRefreshed()),
    expect: () => [
      FuelLogLoadSuccess(
        vehicle: testVehicle,
        vehicles: [testVehicle],
        summary: fuelSummary(average: 13),
      ),
    ],
  );

  blocTest<FuelLogBloc, FuelLogState>(
    'loads another month, and refreshes that month afterwards',
    setUp: () =>
        when(() => getSummary(novemberParams))
            .thenAnswer((_) async => Success(fuelSummary(month: november))),
    build: build,
    seed: loaded,
    act: (bloc) async {
      bloc.add(FuelLogMonthChanged(november));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const FuelLogRefreshed());
    },
    expect: () => [
      FuelLogLoadInProgress(november),
      FuelLogLoadSuccess(
        vehicle: testVehicle,
        vehicles: [testVehicle],
        summary: fuelSummary(month: november),
      ),
    ],
    verify: (_) => verify(() => getSummary(novemberParams)).called(2),
  );

  late StreamController<Result<VehicleSelection>> vehicleStream;

  blocTest<FuelLogBloc, FuelLogState>(
    "drops the old vehicle's entries when the new one fails to load",
    setUp: () {
      vehicleStream = StreamController();
      when(() => watch(any())).thenAnswer((_) => vehicleStream.stream);
      final other = Vehicle(
        id: 'v2',
        type: testVehicle.type,
        make: 'Suzuki',
        model: 'Alto',
        year: 2022,
        registrationNo: 'XYZ-1',
        fuelType: testVehicle.fuelType,
        odometerKm: 100,
        oilIntervalKm: 3000,
        isDefault: true,
        createdAt: testVehicle.createdAt,
      );
      when(
        () => getSummary(
          GetFuelMonthSummaryParams(vehicleId: 'v2', month: december),
        ),
      ).thenAnswer((_) async => const Err(ServerFailure()));
      vehicleStream
        ..add(Success(selectionOf(testVehicle)))
        ..add(Success(selectionOf(other)));
    },
    tearDown: () => vehicleStream.close(),
    build: build,
    act: (bloc) => bloc.add(const FuelLogRequested()),
    expect: () => [
      FuelLogLoadInProgress(december),
      loaded(),
      FuelLogLoadFailure(december, const ServerFailure()),
    ],
  );

  blocTest<FuelLogBloc, FuelLogState>(
    'follows the vehicle the user picks instead of the default',
    setUp: () {
      final other = honda;
      final both = selectionOf(testVehicle, vehicles: [testVehicle, other]);
      when(() => watch(const WatchVehicleSelectionParams()))
          .thenAnswer((_) => Stream.value(Success(both)));
      when(() => watch(WatchVehicleSelectionParams(vehicleId: other.id)))
          .thenAnswer(
            (_) => Stream.value(
              Success(selectionOf(other, vehicles: [testVehicle, other])),
            ),
          );
      when(
        () => getSummary(
          GetFuelMonthSummaryParams(vehicleId: other.id, month: december),
        ),
      ).thenAnswer((_) async => Success(fuelSummary()));
    },
    build: build,
    act: (bloc) async {
      bloc.add(const FuelLogRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(FuelLogVehicleSelected(honda.id));
    },
    expect: () => [
      FuelLogLoadInProgress(december),
      FuelLogLoadSuccess(
        vehicle: testVehicle,
        vehicles: [testVehicle, honda],
        summary: fuelSummary(),
      ),
      FuelLogLoadInProgress(december),
      FuelLogLoadSuccess(
        vehicle: honda,
        vehicles: [testVehicle, honda],
        summary: fuelSummary(),
      ),
    ],
  );
}
