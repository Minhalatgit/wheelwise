import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/sync_oil_reminders.dart';
import 'package:wheelwise/features/oil_change/presentation/bloc/oil_reminder_bloc.dart';

import '../../../../helpers/mocks/oil_change_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';

void main() {
  late MockWatchVehicles watch;
  late MockSyncOilReminders sync;

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const SyncOilRemindersParams([]));
  });

  setUp(() {
    watch = MockWatchVehicles();
    sync = MockSyncOilReminders();
    when(() => watch(any()))
        .thenAnswer((_) => Stream.value(Success([corolla])));
    when(() => sync(any())).thenAnswer((_) async => const Success(null));
  });

  OilReminderBloc build() =>
      OilReminderBloc(watchVehicles: watch, syncReminders: sync);

  blocTest<OilReminderBloc, OilReminderState>(
    'syncs every vehicle while started',
    build: build,
    act: (bloc) => bloc.add(const OilReminderStarted()),
    expect: () => [const OilReminderWatching()],
    verify: (_) => verify(
      () => sync(SyncOilRemindersParams([corolla], allVehicleIds: {'v1'})),
    ).called(1),
  );

  blocTest<OilReminderBloc, OilReminderState>(
    'cancels everything when stopped',
    build: build,
    seed: () => const OilReminderWatching(),
    act: (bloc) => bloc.add(const OilReminderStopped()),
    expect: () => [const OilReminderIdle()],
    verify: (_) =>
        verify(() => sync(const SyncOilRemindersParams([], allVehicleIds: {})))
            .called(1),
  );
}
