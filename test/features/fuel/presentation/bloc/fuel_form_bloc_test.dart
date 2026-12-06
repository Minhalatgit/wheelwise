import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/watch_vehicle_selection.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/fuel/domain/usecases/add_fuel_entry.dart';
import 'package:wheelwise/features/fuel/domain/usecases/delete_fuel_entry.dart';
import 'package:wheelwise/features/fuel/domain/usecases/get_fuel_entry.dart';
import 'package:wheelwise/features/fuel/domain/usecases/update_fuel_entry.dart';
import 'package:wheelwise/features/fuel/presentation/bloc/fuel_form_bloc.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/get_vehicle.dart';

import '../../../../helpers/mocks/fuel_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart' show honda, selectionOf;
import '../../fuel_test_data.dart';

void main() {
  late MockWatchVehicleSelection watch;
  late MockGetVehicle getVehicle;
  late MockGetFuelEntry getEntry;
  late MockAddFuelEntry add;
  late MockUpdateFuelEntry update;
  late MockDeleteFuelEntry delete;

  final entry = fuelEntry();
  final addParams = AddFuelEntryParams(vehicleId: 'v1', details: fuelDetails());
  final updateParams = UpdateFuelEntryParams(
    original: entry,
    details: fuelDetails(litres: 30),
  );

  setUpAll(() => registerFallbackValue(const WatchVehicleSelectionParams()));

  setUp(() {
    watch = MockWatchVehicleSelection();
    getVehicle = MockGetVehicle();
    getEntry = MockGetFuelEntry();
    add = MockAddFuelEntry();
    update = MockUpdateFuelEntry();
    delete = MockDeleteFuelEntry();
    when(() => watch(any()))
        .thenAnswer((_) => Stream.value(Success(selectionOf(testVehicle))));
    when(() => getEntry(const GetFuelEntryParams('f1')))
        .thenAnswer((_) async => Success(entry));
    when(() => getVehicle(const GetVehicleParams('v1')))
        .thenAnswer((_) async => Success(testVehicle));
    when(() => add(addParams)).thenAnswer((_) async => Success(entry));
    when(() => update(updateParams)).thenAnswer((_) async => Success(entry));
    when(() => delete(const DeleteFuelEntryParams('f1')))
        .thenAnswer((_) async => const Success(null));
  });

  FuelFormBloc build() => FuelFormBloc(
    watchVehicleSelection: watch,
    getVehicle: getVehicle,
    getFuelEntry: getEntry,
    addFuelEntry: add,
    updateFuelEntry: update,
    deleteFuelEntry: delete,
  );

  FuelFormReady creating() =>
      FuelFormReady(vehicle: testVehicle, vehicles: [testVehicle]);
  FuelFormReady editing() => FuelFormReady(vehicle: testVehicle, entry: entry);

  group('started', () {
    blocTest<FuelFormBloc, FuelFormState>(
      'for a new entry uses the default vehicle',
      build: build,
      act: (bloc) => bloc.add(const FuelFormStarted()),
      expect: () => [const FuelFormLoadInProgress(), creating()],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'for a new entry can open for another vehicle, and Retry keeps it',
      setUp: () =>
          when(() => watch(WatchVehicleSelectionParams(vehicleId: honda.id)))
              .thenAnswer(
                (_) => Stream.value(
                  Success(selectionOf(honda, vehicles: [testVehicle, honda])),
                ),
              ),
      build: build,
      act: (bloc) async {
        bloc.add(FuelFormStarted(vehicleId: honda.id));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const FuelFormStarted());
      },
      expect: () => [
        const FuelFormLoadInProgress(),
        FuelFormReady(vehicle: honda, vehicles: [testVehicle, honda]),
        const FuelFormLoadInProgress(),
        FuelFormReady(vehicle: honda, vehicles: [testVehicle, honda]),
      ],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'without a vehicle says so',
      setUp: () =>
          when(() => watch(any()))
              .thenAnswer((_) => Stream.value(Success(selectionOf(null)))),
      build: build,
      act: (bloc) => bloc.add(const FuelFormStarted()),
      expect: () => const [FuelFormLoadInProgress(), FuelFormNoVehicle()],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'fails when the vehicle fails',
      setUp: () =>
          when(() => watch(any()))
              .thenAnswer((_) => Stream.value(const Err(NetworkFailure()))),
      build: build,
      act: (bloc) => bloc.add(const FuelFormStarted()),
      expect: () => const [
        FuelFormLoadInProgress(),
        FuelFormLoadFailure(failure: NetworkFailure()),
      ],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'for editing loads the entry and its vehicle',
      build: build,
      act: (bloc) => bloc.add(const FuelFormStarted(entryId: 'f1')),
      expect: () => [const FuelFormLoadInProgress(), editing()],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'fails when the entry fails',
      setUp: () =>
          when(() => getEntry(const GetFuelEntryParams('f1')))
              .thenAnswer((_) async => const Err(NotFoundFailure())),
      build: build,
      act: (bloc) => bloc.add(const FuelFormStarted(entryId: 'f1')),
      expect: () => const [
        FuelFormLoadInProgress(),
        FuelFormLoadFailure(entryId: 'f1', failure: NotFoundFailure()),
      ],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      "fails when the entry's vehicle fails",
      setUp: () =>
          when(() => getVehicle(const GetVehicleParams('v1')))
              .thenAnswer((_) async => const Err(ServerFailure())),
      build: build,
      act: (bloc) => bloc.add(const FuelFormStarted(entryId: 'f1')),
      expect: () => const [
        FuelFormLoadInProgress(),
        FuelFormLoadFailure(entryId: 'f1', failure: ServerFailure()),
      ],
    );
  });

  group('submitted', () {
    blocTest<FuelFormBloc, FuelFormState>(
      'adds a new entry once, even when tapped twice',
      build: build,
      seed: creating,
      act: (bloc) => bloc
        ..add(FuelFormSubmitted(fuelDetails()))
        ..add(FuelFormSubmitted(fuelDetails())),
      expect: () => [
        FuelFormSubmitInProgress(vehicle: testVehicle, vehicles: [testVehicle]),
        FuelFormSubmitSuccess(vehicle: testVehicle, vehicles: [testVehicle]),
      ],
      verify: (_) => verify(() => add(addParams)).called(1),
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'updates the edited entry',
      build: build,
      seed: editing,
      act: (bloc) => bloc.add(FuelFormSubmitted(fuelDetails(litres: 30))),
      expect: () => [
        FuelFormSubmitInProgress(vehicle: testVehicle, entry: entry),
        FuelFormSubmitSuccess(vehicle: testVehicle, entry: entry),
      ],
      verify: (_) => verify(() => update(updateParams)).called(1),
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'reports a failed save',
      setUp: () =>
          when(() => add(addParams))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: build,
      seed: creating,
      act: (bloc) => bloc.add(FuelFormSubmitted(fuelDetails())),
      expect: () => [
        FuelFormSubmitInProgress(vehicle: testVehicle, vehicles: [testVehicle]),
        FuelFormSubmitFailure(
          vehicle: testVehicle,
          vehicles: [testVehicle],
          failure: const NetworkFailure(),
        ),
      ],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'is ignored before the form is ready',
      build: build,
      act: (bloc) => bloc.add(FuelFormSubmitted(fuelDetails())),
      expect: () => const <FuelFormState>[],
    );
  });

  group('vehicle selected', () {
    final other = honda;

    blocTest<FuelFormBloc, FuelFormState>(
      'switches a new entry to the picked vehicle',
      build: build,
      seed: () =>
          FuelFormReady(vehicle: testVehicle, vehicles: [testVehicle, other]),
      act: (bloc) => bloc.add(FuelFormVehicleSelected(other)),
      expect: () => [
        FuelFormReady(vehicle: other, vehicles: [testVehicle, other]),
      ],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'ignores a vehicle that is not in the list',
      build: build,
      seed: creating,
      act: (bloc) => bloc.add(FuelFormVehicleSelected(other)),
      expect: () => const <FuelFormState>[],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'keeps the vehicle of an edited entry',
      build: build,
      seed: () => FuelFormReady(
        vehicle: testVehicle,
        vehicles: [testVehicle, other],
        entry: entry,
      ),
      act: (bloc) => bloc.add(FuelFormVehicleSelected(other)),
      expect: () => const <FuelFormState>[],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'saves the entry for the picked vehicle',
      setUp: () => when(
        () => add(
          AddFuelEntryParams(vehicleId: honda.id, details: fuelDetails()),
        ),
      ).thenAnswer((_) async => Success(entry)),
      build: build,
      seed: () =>
          FuelFormReady(vehicle: testVehicle, vehicles: [testVehicle, other]),
      act: (bloc) async {
        bloc.add(FuelFormVehicleSelected(other));
        await Future<void>.delayed(Duration.zero);
        bloc.add(FuelFormSubmitted(fuelDetails()));
      },
      verify: (_) => verify(
        () => add(
          AddFuelEntryParams(vehicleId: other.id, details: fuelDetails()),
        ),
      ).called(1),
    );
  });

  group('deleted', () {
    blocTest<FuelFormBloc, FuelFormState>(
      'deletes the edited entry',
      build: build,
      seed: editing,
      act: (bloc) => bloc.add(const FuelFormDeleted()),
      expect: () => [
        FuelFormSubmitInProgress(vehicle: testVehicle, entry: entry),
        FuelFormDeleteSuccess(vehicle: testVehicle, entry: entry),
      ],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'reports a failed delete',
      setUp: () =>
          when(() => delete(const DeleteFuelEntryParams('f1')))
              .thenAnswer((_) async => const Err(ServerFailure())),
      build: build,
      seed: editing,
      act: (bloc) => bloc.add(const FuelFormDeleted()),
      expect: () => [
        FuelFormSubmitInProgress(vehicle: testVehicle, entry: entry),
        FuelFormSubmitFailure(
          vehicle: testVehicle,
          entry: entry,
          failure: const ServerFailure(),
        ),
      ],
    );

    blocTest<FuelFormBloc, FuelFormState>(
      'is ignored for a new entry',
      build: build,
      seed: creating,
      act: (bloc) => bloc.add(const FuelFormDeleted()),
      expect: () => const <FuelFormState>[],
    );
  });
}
