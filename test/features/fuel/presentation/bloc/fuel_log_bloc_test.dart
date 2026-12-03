import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/fuel/domain/usecases/get_fuel_month_summary.dart';
import 'package:wheelwise/features/fuel/presentation/bloc/fuel_log_bloc.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';

import '../../../../helpers/mocks/fuel_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../fuel_test_data.dart';

void main() {
  late MockWatchDefaultVehicle watch;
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

  void vehicleIs(Result<Vehicle?> result) =>
      when(() => watch(any())).thenAnswer((_) => Stream.value(result));

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(decemberParams);
  });

  setUp(() {
    watch = MockWatchDefaultVehicle();
    getSummary = MockGetFuelMonthSummary();
    vehicleIs(Success(testVehicle));
    when(() => getSummary(decemberParams))
        .thenAnswer((_) async => Success(fuelSummary()));
  });

  FuelLogBloc build() => FuelLogBloc(
    watchDefaultVehicle: watch,
    getFuelMonthSummary: getSummary,
    clock: () => today,
  );

  FuelLogLoadSuccess loaded() =>
      FuelLogLoadSuccess(vehicle: testVehicle, summary: fuelSummary());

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
    setUp: () => vehicleIs(const Success(null)),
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
        summary: fuelSummary(month: november),
      ),
    ],
    verify: (_) => verify(() => getSummary(novemberParams)).called(2),
  );

  late StreamController<Result<Vehicle?>> vehicleStream;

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
        ..add(Success(testVehicle))
        ..add(Success(other));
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
}
