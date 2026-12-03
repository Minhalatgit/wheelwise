import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_change_overview.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_reminder.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/sync_oil_reminders.dart';

import '../../../../helpers/mocks/oil_change_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../oil_change_test_data.dart';

void main() {
  late MockOilChangeRepository changes;
  late MockOilReminderRepository reminders;
  var now = DateTime(2026, 12, 3);

  // Last change at 46,000 with a 3,000 km interval: 0 km left at 49,000.
  final dueCorolla = corolla.copyWithOdometer(48800);

  SyncOilReminders sync() =>
      SyncOilReminders(changes, reminders, const FakeTexts(), now: () => now);

  void stubOverview({bool km = true, bool time = true}) {
    when(() => changes.getOverview('v1')).thenAnswer(
      (_) async => Success(
        OilChangeOverview(
          history: [lastChange],
          settings: settings.copyWith(kmReminder: km, timeReminder: time),
        ),
      ),
    );
  }

  setUpAll(() {
    registerFallbackValue(
      const OilReminder(
        vehicleId: '',
        kind: OilReminderKind.time,
        cycle: '',
        title: '',
        body: '',
        channelName: '',
      ),
    );
    registerFallbackValue(OilReminderKind.time);
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    now = DateTime(2026, 12, 3);
    changes = MockOilChangeRepository();
    reminders = MockOilReminderRepository();
    when(reminders.hasPermission).thenAnswer((_) async => const Success(true));
    when(() => reminders.showOnce(any()))
        .thenAnswer((_) async => const Success(null));
    when(() => reminders.schedule(any(), any()))
        .thenAnswer((_) async => const Success(null));
    when(() => reminders.cancel(any(), any()))
        .thenAnswer((_) async => const Success(null));
    when(() => reminders.retainOnly(any()))
        .thenAnswer((_) async => const Success(null));
  });

  test('leaves the km reminder to push where push works', () async {
    stubOverview();

    await SyncOilReminders(
      changes,
      reminders,
      const FakeTexts(),
      now: () => now,
      pushSendsDistance: true,
    )(SyncOilRemindersParams([dueCorolla]));

    verifyNever(() => reminders.showOnce(any()));
    verify(() => reminders.schedule(any(), any())).called(1);
  });

  test('shows the km reminder and schedules the time reminder', () async {
    stubOverview();

    await sync()(SyncOilRemindersParams([dueCorolla]));

    verify(
      () => reminders.showOnce(
        const OilReminder(
          vehicleId: 'v1',
          kind: OilReminderKind.distance,
          cycle: 'o2',
          title: 'title Toyota Corolla',
          body: 'km 200',
          channelName: 'channel',
        ),
      ),
    ).called(1);
    verify(() => reminders.schedule(any(), DateTime(2027, 1, 12, 9))).called(1);
  });

  test('shows an overdue time reminder at once', () async {
    now = DateTime(2027, 2);
    stubOverview(km: false);

    await sync()(SyncOilRemindersParams([dueCorolla]));

    final shown =
        verify(() => reminders.showOnce(captureAny())).captured.single
            as OilReminder;
    expect(shown.kind, OilReminderKind.time);
    expect(shown.cycle, 'o2:2027-01-12');
  });

  test('cancels reminders that are off or not due', () async {
    stubOverview(time: false);

    await sync()(SyncOilRemindersParams([corolla]));

    verify(() => reminders.cancel('v1', OilReminderKind.distance)).called(1);
    verify(() => reminders.cancel('v1', OilReminderKind.time)).called(1);
    verifyNever(() => reminders.showOnce(any()));
  });

  test('does nothing without permission', () async {
    when(reminders.hasPermission).thenAnswer((_) async => const Success(false));

    await sync()(SyncOilRemindersParams([dueCorolla]));

    verifyNever(() => changes.getOverview(any()));
    verifyNever(() => reminders.showOnce(any()));
  });

  test('drops reminders of vehicles that are gone', () async {
    await sync()(const SyncOilRemindersParams([], allVehicleIds: {}));

    verify(() => reminders.retainOnly({})).called(1);
    verifyNever(reminders.hasPermission);
  });

  test('returns a load failure', () async {
    when(() => changes.getOverview('v1'))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    final result = await sync()(SyncOilRemindersParams([corolla]));

    expect((result as Err).failure, const NetworkFailure());
  });
}
