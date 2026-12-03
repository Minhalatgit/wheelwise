import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/delete_oil_change.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/get_oil_change_overview.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/update_oil_reminder_settings.dart';

import '../../../../helpers/mocks/oil_change_mocks.dart';
import '../../oil_change_test_data.dart';

void main() {
  late MockOilChangeRepository changes;
  late MockOilReminderRepository reminders;

  setUp(() {
    changes = MockOilChangeRepository();
    reminders = MockOilReminderRepository();
  });

  test('GetOilChangeOverview returns the repository value', () async {
    when(() => changes.getOverview('v1'))
        .thenAnswer((_) async => Success(overview));

    final result = await GetOilChangeOverview(changes)(
      const GetOilChangeOverviewParams('v1'),
    );

    expect((result as Success).data, overview);
  });

  test('DeleteOilChange deletes by id', () async {
    when(() => changes.deleteOilChange('o1'))
        .thenAnswer((_) async => const Err(ServerFailure()));

    final result = await DeleteOilChange(changes)(
      const DeleteOilChangeParams('o1'),
    );

    expect((result as Err).failure, const ServerFailure());
  });

  group('UpdateOilReminderSettings', () {
    const params = UpdateOilReminderSettingsParams(
      vehicleId: 'v1',
      settings: settings,
      turnsOn: true,
    );

    setUp(() {
      when(() => changes.updateReminderSettings('v1', settings))
          .thenAnswer((_) async => const Success(null));
    });

    test('asks permission when turning on, saves even if refused', () async {
      when(reminders.requestPermission)
          .thenAnswer((_) async => const Success(false));

      final result = await UpdateOilReminderSettings(changes, reminders)(
        params,
      );

      expect((result as Success).data, isFalse);
      verify(() => changes.updateReminderSettings('v1', settings)).called(1);
    });

    test('does not ask when turning off', () async {
      final result = await UpdateOilReminderSettings(changes, reminders)(
        const UpdateOilReminderSettingsParams(
          vehicleId: 'v1',
          settings: settings,
          turnsOn: false,
        ),
      );

      expect((result as Success).data, isTrue);
      verifyNever(reminders.requestPermission);
    });

    test('returns the save failure', () async {
      when(reminders.requestPermission)
          .thenAnswer((_) async => const Success(true));
      when(() => changes.updateReminderSettings('v1', settings))
          .thenAnswer((_) async => const Err(NetworkFailure()));

      final result = await UpdateOilReminderSettings(changes, reminders)(
        params,
      );

      expect((result as Err).failure, const NetworkFailure());
    });
  });
}
