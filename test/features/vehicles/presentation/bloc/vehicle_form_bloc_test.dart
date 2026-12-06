import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/add_vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/delete_vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/get_vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/update_vehicle.dart';
import 'package:wheelwise/features/vehicles/presentation/bloc/vehicle_form_bloc.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';

void main() {
  late MockGetVehicle getVehicle;
  late MockAddVehicle addVehicle;
  late MockUpdateVehicle updateVehicle;
  late MockDeleteVehicle deleteVehicle;

  setUpAll(() {
    registerFallbackValue(const GetVehicleParams(''));
    registerFallbackValue(const AddVehicleParams(hondaDetails));
    registerFallbackValue(
      const UpdateVehicleParams(id: '', details: hondaDetails),
    );
    registerFallbackValue(const DeleteVehicleParams(''));
  });

  setUp(() {
    getVehicle = MockGetVehicle();
    addVehicle = MockAddVehicle();
    updateVehicle = MockUpdateVehicle();
    deleteVehicle = MockDeleteVehicle();
  });

  VehicleFormBloc buildBloc() => VehicleFormBloc(
    getVehicle: getVehicle,
    addVehicle: addVehicle,
    updateVehicle: updateVehicle,
    deleteVehicle: deleteVehicle,
  );

  test('initial state is VehicleFormInitial', () {
    expect(buildBloc().state, const VehicleFormInitial());
  });

  group('VehicleFormStarted', () {
    blocTest<VehicleFormBloc, VehicleFormState>(
      'is ready with an empty form when adding',
      build: buildBloc,
      act: (bloc) => bloc.add(const VehicleFormStarted()),
      expect: () => const [VehicleFormReady()],
      verify: (_) => verifyNever(() => getVehicle(any())),
    );

    blocTest<VehicleFormBloc, VehicleFormState>(
      'loads the vehicle when editing',
      setUp: () =>
          when(() => getVehicle(any())).thenAnswer((_) async => Success(honda)),
      build: buildBloc,
      act: (bloc) => bloc.add(const VehicleFormStarted(vehicleId: 'v2')),
      expect: () => [
        const VehicleFormLoadInProgress(),
        VehicleFormReady(vehicle: honda),
      ],
      verify: (_) =>
          verify(() => getVehicle(const GetVehicleParams('v2'))).called(1),
    );

    blocTest<VehicleFormBloc, VehicleFormState>(
      'reports a load failure with the id for Retry',
      setUp: () =>
          when(() => getVehicle(any()))
              .thenAnswer((_) async => const Err(NotFoundFailure())),
      build: buildBloc,
      act: (bloc) => bloc.add(const VehicleFormStarted(vehicleId: 'v2')),
      expect: () => const [
        VehicleFormLoadInProgress(),
        VehicleFormLoadFailure(vehicleId: 'v2', failure: NotFoundFailure()),
      ],
    );
  });

  group('VehicleFormSubmitted', () {
    blocTest<VehicleFormBloc, VehicleFormState>(
      'adds a new vehicle',
      setUp: () =>
          when(() => addVehicle(any())).thenAnswer((_) async => Success(honda)),
      build: buildBloc,
      seed: () => const VehicleFormReady(),
      act: (bloc) => bloc.add(const VehicleFormSubmitted(hondaDetails)),
      expect: () => const [
        VehicleFormSubmitInProgress(),
        VehicleFormSubmitSuccess(),
      ],
      verify: (_) {
        verify(() => addVehicle(const AddVehicleParams(hondaDetails)))
            .called(1);
        verifyNever(() => updateVehicle(any()));
      },
    );

    blocTest<VehicleFormBloc, VehicleFormState>(
      'updates the vehicle being edited',
      setUp: () =>
          when(() => updateVehicle(any()))
              .thenAnswer((_) async => Success(honda)),
      build: buildBloc,
      seed: () => VehicleFormReady(vehicle: honda),
      act: (bloc) => bloc.add(const VehicleFormSubmitted(hondaDetails)),
      expect: () => [
        VehicleFormSubmitInProgress(vehicle: honda),
        VehicleFormSubmitSuccess(vehicle: honda),
      ],
      verify: (_) {
        verify(
          () => updateVehicle(
            const UpdateVehicleParams(id: 'v2', details: hondaDetails),
          ),
        ).called(1);
        verifyNever(() => addVehicle(any()));
      },
    );

    blocTest<VehicleFormBloc, VehicleFormState>(
      'reports a save failure and stays editable',
      setUp: () =>
          when(() => addVehicle(any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: buildBloc,
      seed: () => const VehicleFormReady(),
      act: (bloc) => bloc.add(const VehicleFormSubmitted(hondaDetails)),
      expect: () => const [
        VehicleFormSubmitInProgress(),
        VehicleFormSubmitFailure(failure: NetworkFailure()),
      ],
    );

    blocTest<VehicleFormBloc, VehicleFormState>(
      'a duplicate registration number fails the save with its reason',
      setUp: () => when(() => addVehicle(any())).thenAnswer(
        (_) async => const Err(
          ValidationFailure(ValidationReason.duplicateRegistration),
        ),
      ),
      build: buildBloc,
      seed: () => const VehicleFormReady(),
      act: (bloc) => bloc.add(const VehicleFormSubmitted(hondaDetails)),
      expect: () => const [
        VehicleFormSubmitInProgress(),
        VehicleFormSubmitFailure(
          failure: ValidationFailure(ValidationReason.duplicateRegistration),
        ),
      ],
      verify: (bloc) => expect(bloc.state.isDuplicateRegistration, isTrue),
    );

    blocTest<VehicleFormBloc, VehicleFormState>(
      'can try again after a failure',
      setUp: () =>
          when(() => addVehicle(any())).thenAnswer((_) async => Success(honda)),
      build: buildBloc,
      seed: () => const VehicleFormSubmitFailure(failure: NetworkFailure()),
      act: (bloc) => bloc.add(const VehicleFormSubmitted(hondaDetails)),
      expect: () => const [
        VehicleFormSubmitInProgress(),
        VehicleFormSubmitSuccess(),
      ],
    );

    blocTest<VehicleFormBloc, VehicleFormState>(
      'is ignored once saved',
      build: buildBloc,
      seed: () => const VehicleFormSubmitSuccess(),
      act: (bloc) => bloc.add(const VehicleFormSubmitted(hondaDetails)),
      expect: () => const <VehicleFormState>[],
      verify: (_) => verifyNever(() => addVehicle(any())),
    );

    blocTest<VehicleFormBloc, VehicleFormState>(
      'is ignored before the form is ready',
      build: buildBloc,
      act: (bloc) => bloc.add(const VehicleFormSubmitted(hondaDetails)),
      expect: () => const <VehicleFormState>[],
      verify: (_) => verifyNever(() => addVehicle(any())),
    );
  });

  group('VehicleFormDeleted', () {
    blocTest<VehicleFormBloc, VehicleFormState>(
      'deletes the vehicle being edited',
      setUp: () =>
          when(() => deleteVehicle(any()))
              .thenAnswer((_) async => const Success(null)),
      build: buildBloc,
      seed: () => VehicleFormReady(vehicle: honda),
      act: (bloc) => bloc.add(const VehicleFormDeleted()),
      expect: () => [
        VehicleFormSubmitInProgress(vehicle: honda),
        VehicleFormDeleteSuccess(vehicle: honda),
      ],
      verify: (_) =>
          verify(() => deleteVehicle(const DeleteVehicleParams('v2')))
              .called(1),
    );

    blocTest<VehicleFormBloc, VehicleFormState>(
      'reports a delete failure',
      setUp: () =>
          when(() => deleteVehicle(any()))
              .thenAnswer((_) async => const Err(ServerFailure())),
      build: buildBloc,
      seed: () => VehicleFormReady(vehicle: honda),
      act: (bloc) => bloc.add(const VehicleFormDeleted()),
      expect: () => [
        VehicleFormSubmitInProgress(vehicle: honda),
        VehicleFormSubmitFailure(
          vehicle: honda,
          failure: const ServerFailure(),
        ),
      ],
    );

    blocTest<VehicleFormBloc, VehicleFormState>(
      'does nothing when adding a vehicle',
      build: buildBloc,
      seed: () => const VehicleFormReady(),
      act: (bloc) => bloc.add(const VehicleFormDeleted()),
      expect: () => const <VehicleFormState>[],
      verify: (_) => verifyNever(() => deleteVehicle(any())),
    );

    blocTest<VehicleFormBloc, VehicleFormState>(
      'is ignored while saving',
      build: buildBloc,
      seed: () => VehicleFormSubmitInProgress(vehicle: honda),
      act: (bloc) => bloc.add(const VehicleFormDeleted()),
      expect: () => const <VehicleFormState>[],
      verify: (_) => verifyNever(() => deleteVehicle(any())),
    );
  });
}
