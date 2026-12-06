import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_selection.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/watch_vehicle_selection.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/log_oil_change.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/sync_oil_reminders.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_change_log_bloc.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/get_vehicle.dart';

import '../../../../helpers/mocks/oil_change_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../oil_change_test_data.dart';

void main() {
  late MockWatchVehicleSelection watch;
  late MockGetVehicle getVehicle;
  late MockLogOilChange log;
  late MockSyncOilReminders sync;

  final submitted = OilChangeLogSubmitted(
    date: details.date,
    odometerKm: details.odometerKm,
    cost: details.cost,
    oilDescription: details.oilDescription,
  );

  setUpAll(() {
    registerFallbackValue(const WatchVehicleSelectionParams());
    registerFallbackValue(const GetVehicleParams('v1'));
    registerFallbackValue(LogOilChangeParams(details));
    registerFallbackValue(const SyncOilRemindersParams([]));
  });

  setUp(() {
    watch = MockWatchVehicleSelection();
    getVehicle = MockGetVehicle();
    log = MockLogOilChange();
    sync = MockSyncOilReminders();
    when(() => watch(any()))
        .thenAnswer((_) => Stream.value(Success(selectionOf(corolla))));
    when(() => getVehicle(any())).thenAnswer((_) async => Success(corolla));
    when(() => log(any())).thenAnswer((_) async => const Success(true));
    when(() => sync(any())).thenAnswer((_) async => const Success(null));
  });

  OilChangeLogBloc build() => OilChangeLogBloc(
    watchVehicleSelection: watch,
    getVehicle: getVehicle,
    logOilChange: log,
    syncReminders: sync,
  );

  for (final (name, result, state)
      in <(String, Result<VehicleSelection>, OilChangeLogState)>[
        (
          'ready',
          Success(selectionOf(corolla)),
          OilChangeLogReady(corolla, [corolla]),
        ),
        (
          'no vehicle',
          Success(selectionOf(null)),
          const OilChangeLogNoVehicle(),
        ),
        (
          'failure',
          const Err(NetworkFailure()),
          const OilChangeLogLoadFailure(NetworkFailure()),
        ),
      ]) {
    blocTest<OilChangeLogBloc, OilChangeLogState>(
      'starts: $name',
      setUp: () =>
          when(() => watch(any())).thenAnswer((_) => Stream.value(result)),
      build: build,
      act: (bloc) => bloc.add(const OilChangeLogStarted()),
      expect: () => [const OilChangeLogLoadInProgress(), state],
    );
  }

  blocTest<OilChangeLogBloc, OilChangeLogState>(
    'can open for another vehicle, and Retry keeps it',
    setUp: () =>
        when(() => watch(WatchVehicleSelectionParams(vehicleId: honda.id)))
            .thenAnswer(
              (_) => Stream.value(
                Success(selectionOf(honda, vehicles: [corolla, honda])),
              ),
            ),
    build: build,
    act: (bloc) async {
      bloc.add(OilChangeLogStarted(vehicleId: honda.id));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const OilChangeLogStarted());
    },
    expect: () => [
      const OilChangeLogLoadInProgress(),
      OilChangeLogReady(honda, [corolla, honda]),
      const OilChangeLogLoadInProgress(),
      OilChangeLogReady(honda, [corolla, honda]),
    ],
  );

  blocTest<OilChangeLogBloc, OilChangeLogState>(
    'switches to the picked vehicle',
    build: build,
    seed: () => OilChangeLogReady(corolla, [corolla, honda]),
    act: (bloc) => bloc.add(OilChangeLogVehicleSelected(honda)),
    expect: () => [
      OilChangeLogReady(honda, [corolla, honda]),
    ],
  );

  blocTest<OilChangeLogBloc, OilChangeLogState>(
    'ignores a vehicle that is not in the list',
    build: build,
    seed: () => OilChangeLogReady(corolla, [corolla]),
    act: (bloc) => bloc.add(OilChangeLogVehicleSelected(honda)),
    expect: () => const <OilChangeLogState>[],
  );

  blocTest<OilChangeLogBloc, OilChangeLogState>(
    'logs for the picked vehicle',
    build: build,
    seed: () => OilChangeLogReady(corolla, [corolla, honda]),
    act: (bloc) async {
      bloc.add(OilChangeLogVehicleSelected(honda));
      await Future<void>.delayed(Duration.zero);
      bloc.add(submitted);
    },
    verify: (_) {
      final params =
          verify(() => log(captureAny())).captured.single as LogOilChangeParams;
      expect(params.details.vehicleId, honda.id);
    },
  );

  blocTest<OilChangeLogBloc, OilChangeLogState>(
    'logs and syncs reminders',
    build: build,
    seed: () => OilChangeLogReady(corolla, [corolla]),
    act: (bloc) => bloc.add(submitted),
    expect: () => [
      OilChangeLogSubmitInProgress(corolla, [corolla]),
      OilChangeLogSubmitSuccess(corolla, [corolla]),
    ],
    verify: (_) {
      verify(() => log(LogOilChangeParams(details))).called(1);
      verify(() => sync(SyncOilRemindersParams([corolla]))).called(1);
    },
  );

  blocTest<OilChangeLogBloc, OilChangeLogState>(
    'reports a refused permission',
    setUp: () =>
        when(() => log(any())).thenAnswer((_) async => const Success(false)),
    build: build,
    seed: () => OilChangeLogReady(corolla, [corolla]),
    act: (bloc) => bloc.add(submitted),
    skip: 1,
    expect: () => [
      OilChangeLogSubmitSuccess(corolla, [corolla], permissionDenied: true),
    ],
  );

  blocTest<OilChangeLogBloc, OilChangeLogState>(
    'keeps the form on failure',
    setUp: () =>
        when(() => log(any()))
            .thenAnswer((_) async => const Err(ServerFailure())),
    build: build,
    seed: () => OilChangeLogReady(corolla, [corolla]),
    act: (bloc) => bloc.add(submitted),
    expect: () => [
      OilChangeLogSubmitInProgress(corolla, [corolla]),
      OilChangeLogSubmitFailure(corolla, [corolla], const ServerFailure()),
    ],
  );
}
