import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/log_oil_change.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/sync_oil_reminders.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_change_log_bloc.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/get_vehicle.dart';

import '../../../../helpers/mocks/oil_change_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../oil_change_test_data.dart';

void main() {
  late MockWatchDefaultVehicle watch;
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
    registerFallbackValue(const NoParams());
    registerFallbackValue(const GetVehicleParams('v1'));
    registerFallbackValue(LogOilChangeParams(details));
    registerFallbackValue(const SyncOilRemindersParams([]));
  });

  setUp(() {
    watch = MockWatchDefaultVehicle();
    getVehicle = MockGetVehicle();
    log = MockLogOilChange();
    sync = MockSyncOilReminders();
    when(() => watch(any())).thenAnswer((_) => Stream.value(Success(corolla)));
    when(() => getVehicle(any())).thenAnswer((_) async => Success(corolla));
    when(() => log(any())).thenAnswer((_) async => const Success(true));
    when(() => sync(any())).thenAnswer((_) async => const Success(null));
  });

  OilChangeLogBloc build() => OilChangeLogBloc(
    watchDefaultVehicle: watch,
    getVehicle: getVehicle,
    logOilChange: log,
    syncReminders: sync,
  );

  for (final (name, result, state)
      in <(String, Result<Vehicle?>, OilChangeLogState)>[
        ('ready', Success(corolla), OilChangeLogReady(corolla)),
        ('no vehicle', const Success(null), const OilChangeLogNoVehicle()),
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
    'logs and syncs reminders',
    build: build,
    seed: () => OilChangeLogReady(corolla),
    act: (bloc) => bloc.add(submitted),
    expect: () => [
      OilChangeLogSubmitInProgress(corolla),
      OilChangeLogSubmitSuccess(corolla),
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
    seed: () => OilChangeLogReady(corolla),
    act: (bloc) => bloc.add(submitted),
    skip: 1,
    expect: () => [OilChangeLogSubmitSuccess(corolla, permissionDenied: true)],
  );

  blocTest<OilChangeLogBloc, OilChangeLogState>(
    'keeps the form on failure',
    setUp: () =>
        when(() => log(any()))
            .thenAnswer((_) async => const Err(ServerFailure())),
    build: build,
    seed: () => OilChangeLogReady(corolla),
    act: (bloc) => bloc.add(submitted),
    expect: () => [
      OilChangeLogSubmitInProgress(corolla),
      OilChangeLogSubmitFailure(corolla, const ServerFailure()),
    ],
  );
}
