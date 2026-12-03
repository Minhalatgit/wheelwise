import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_change_overview.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/delete_oil_change.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/get_oil_change_overview.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/sync_oil_reminders.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/update_oil_reminder_settings.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_change_bloc.dart';

import '../../../../helpers/mocks/oil_change_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../oil_change_test_data.dart';

void main() {
  late MockWatchDefaultVehicle watch;
  late MockGetOilChangeOverview getOverview;
  late MockDeleteOilChange delete;
  late MockUpdateOilReminderSettings update;
  late MockSyncOilReminders sync;

  final off = settings.copyWith(kmReminder: false);
  final updated = OilChangeOverview(history: overview.history, settings: off);
  final timeOn = settings.copyWith(timeReminder: true);
  final timed = OilChangeOverview(history: overview.history, settings: timeOn);

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const GetOilChangeOverviewParams('v1'));
    registerFallbackValue(const DeleteOilChangeParams('o1'));
    registerFallbackValue(
      const UpdateOilReminderSettingsParams(
        vehicleId: 'v1',
        settings: settings,
        turnsOn: true,
      ),
    );
    registerFallbackValue(const SyncOilRemindersParams([]));
  });

  setUp(() {
    watch = MockWatchDefaultVehicle();
    getOverview = MockGetOilChangeOverview();
    delete = MockDeleteOilChange();
    update = MockUpdateOilReminderSettings();
    sync = MockSyncOilReminders();
    when(() => watch(any())).thenAnswer((_) => Stream.value(Success(corolla)));
    when(() => getOverview(any())).thenAnswer((_) async => Success(overview));
    when(() => delete(any())).thenAnswer((_) async => const Success(null));
    when(() => update(any())).thenAnswer((_) async => const Success(true));
    when(() => sync(any())).thenAnswer((_) async => const Success(null));
  });

  OilChangeBloc build() => OilChangeBloc(
    watchDefaultVehicle: watch,
    getOverview: getOverview,
    deleteOilChange: delete,
    updateSettings: update,
    syncReminders: sync,
  );

  final loaded = OilChangeLoadSuccess(corolla, overview);

  blocTest<OilChangeBloc, OilChangeState>(
    'loads the default vehicle',
    build: build,
    act: (bloc) => bloc.add(const OilChangeRequested()),
    expect: () => [const OilChangeLoadInProgress(), loaded],
  );

  blocTest<OilChangeBloc, OilChangeState>(
    'shows no vehicle',
    setUp: () =>
        when(() => watch(any()))
            .thenAnswer((_) => Stream.value(const Success(null))),
    build: build,
    act: (bloc) => bloc.add(const OilChangeRequested()),
    expect: () => [const OilChangeLoadInProgress(), const OilChangeNoVehicle()],
  );

  blocTest<OilChangeBloc, OilChangeState>(
    'fails to load',
    setUp: () =>
        when(() => getOverview(any()))
            .thenAnswer((_) async => const Err(NetworkFailure())),
    build: build,
    act: (bloc) => bloc.add(const OilChangeRequested()),
    expect: () => [
      const OilChangeLoadInProgress(),
      const OilChangeLoadFailure(NetworkFailure()),
    ],
  );

  blocTest<OilChangeBloc, OilChangeState>(
    'keeps the data when a refresh fails',
    build: build,
    act: (bloc) async {
      bloc.add(const OilChangeRequested());
      await Future<void>.delayed(Duration.zero);
      when(() => getOverview(any()))
          .thenAnswer((_) async => const Err(NetworkFailure()));
      bloc.add(const OilChangeRefreshed());
    },
    skip: 2,
    expect: () => [
      OilChangeActionFailure(corolla, overview, const NetworkFailure()),
    ],
  );

  blocTest<OilChangeBloc, OilChangeState>(
    'deletes, syncs and reloads',
    build: build,
    seed: () => loaded,
    act: (bloc) => bloc.add(const OilChangeDeleted('o2')),
    expect: () => [OilChangeDeleteSuccess(corolla, overview), loaded],
    verify: (_) {
      verify(() => delete(const DeleteOilChangeParams('o2'))).called(1);
      verify(() => sync(SyncOilRemindersParams([corolla]))).called(1);
    },
  );

  blocTest<OilChangeBloc, OilChangeState>(
    'reports a failed delete',
    setUp: () =>
        when(() => delete(any()))
            .thenAnswer((_) async => const Err(ServerFailure())),
    build: build,
    seed: () => loaded,
    act: (bloc) => bloc.add(const OilChangeDeleted('o2')),
    expect: () => [
      OilChangeActionFailure(corolla, overview, const ServerFailure()),
    ],
  );

  blocTest<OilChangeBloc, OilChangeState>(
    'saves the km reminder toggle',
    build: build,
    seed: () => loaded,
    act: (bloc) => bloc.add(const OilChangeKmReminderToggled(false)),
    expect: () => [OilChangeLoadSuccess(corolla, updated)],
    verify: (_) => verify(
      () => update(
        UpdateOilReminderSettingsParams(
          vehicleId: 'v1',
          settings: off,
          turnsOn: false,
        ),
      ),
    ).called(1),
  );

  blocTest<OilChangeBloc, OilChangeState>(
    'reports a refused permission',
    setUp: () =>
        when(() => update(any())).thenAnswer((_) async => const Success(false)),
    build: build,
    seed: () => loaded,
    act: (bloc) => bloc.add(const OilChangeTimeReminderToggled(true)),
    expect: () => [
      OilChangeLoadSuccess(corolla, timed),
      OilChangePermissionDenied(corolla, timed),
    ],
  );

  blocTest<OilChangeBloc, OilChangeState>(
    'reverts a toggle that failed to save',
    setUp: () =>
        when(() => update(any()))
            .thenAnswer((_) async => const Err(NetworkFailure())),
    build: build,
    seed: () => loaded,
    act: (bloc) => bloc.add(const OilChangeKmReminderToggled(false)),
    expect: () => [
      OilChangeLoadSuccess(corolla, updated),
      OilChangeActionFailure(corolla, overview, const NetworkFailure()),
    ],
  );
}
