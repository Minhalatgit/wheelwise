import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/oil_change/data/models/oil_change_details_model.dart';
import 'package:wheelwise/features/oil_change/data/models/oil_change_model.dart';
import 'package:wheelwise/features/oil_change/data/models/oil_reminder_settings_model.dart';
import 'package:wheelwise/features/oil_change/data/repositories/oil_change_repository_impl.dart';
import 'package:wheelwise/features/oil_change/data/repositories/oil_reminder_repository_impl.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_change_overview.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_reminder.dart';

import '../../../../helpers/mocks/oil_change_mocks.dart';
import '../../oil_change_test_data.dart';

const exceptions = <(AppException, Failure)>[
  (ServerException(), ServerFailure()),
  (NetworkException(), NetworkFailure()),
  (NotFoundException(), NotFoundFailure()),
  (PermissionException(), PermissionFailure()),
  (CacheException(), CacheFailure()),
];

void main() {
  group('OilChangeRepositoryImpl', () {
    late MockOilChangeRemoteDataSource remote;
    late OilChangeRepositoryImpl repository;

    setUpAll(() {
      registerFallbackValue(OilChangeDetailsModel.fromEntity(details));
      registerFallbackValue(OilReminderSettingsModel.fromEntity(settings));
    });

    setUp(() {
      remote = MockOilChangeRemoteDataSource();
      repository = OilChangeRepositoryImpl(remote);
    });

    test('builds the overview', () async {
      when(() => remote.getOilChanges('v1')).thenAnswer(
        (_) async => [
          OilChangeModel(
            id: lastChange.id,
            vehicleId: 'v1',
            date: lastChange.date,
            odometerKm: lastChange.odometerKm,
            cost: lastChange.cost,
            oilDescription: lastChange.oilDescription,
          ),
        ],
      );
      when(
        () => remote.getReminderSettings('v1'),
      ).thenAnswer((_) async => OilReminderSettingsModel.fromEntity(settings));

      final result = await repository.getOverview('v1');

      expect(
        (result as Success).data,
        OilChangeOverview(history: [lastChange], settings: settings),
      );
    });

    test('writes return Success', () async {
      when(() => remote.logOilChange(any())).thenAnswer((_) async {});
      when(() => remote.deleteOilChange('o1')).thenAnswer((_) async {});
      when(() => remote.updateReminderSettings('v1', any()))
          .thenAnswer((_) async {});

      expect(await repository.logOilChange(details), isA<Success<void>>());
      expect(await repository.deleteOilChange('o1'), isA<Success<void>>());
      expect(
        await repository.updateReminderSettings('v1', settings),
        isA<Success<void>>(),
      );
    });

    for (final (exception, failure) in exceptions) {
      test('maps ${exception.runtimeType}', () async {
        when(() => remote.getOilChanges('v1')).thenThrow(exception);
        when(() => remote.logOilChange(any())).thenThrow(exception);
        when(() => remote.deleteOilChange('o1')).thenThrow(exception);
        when(() => remote.updateReminderSettings('v1', any()))
            .thenThrow(exception);

        for (final result in [
          await repository.getOverview('v1'),
          await repository.logOilChange(details),
          await repository.deleteOilChange('o1'),
          await repository.updateReminderSettings('v1', settings),
        ]) {
          expect((result as Err).failure, failure);
        }
      });
    }
  });

  group('OilReminderRepositoryImpl', () {
    late MockLocalNotificationDataSource notifications;
    late MockOilReminderLocalDataSource local;
    late OilReminderRepositoryImpl repository;

    const reminder = OilReminder(
      vehicleId: 'v1',
      kind: OilReminderKind.distance,
      cycle: 'o2',
      title: 't',
      body: 'b',
      channelName: 'c',
    );
    final id = OilReminderRepositoryImpl.notificationId(
      'v1',
      OilReminderKind.distance,
    );

    setUp(() {
      notifications = MockLocalNotificationDataSource();
      local = MockOilReminderLocalDataSource();
      repository = OilReminderRepositoryImpl(notifications, local);
      when(() => local.getShownCycle(any())).thenAnswer((_) async => null);
      when(() => local.setShownCycle(any(), any())).thenAnswer((_) async {});
      when(local.getVehicleIds).thenAnswer((_) async => {});
      when(() => local.setVehicleIds(any())).thenAnswer((_) async {});
      when(
        () =>
            notifications.show(id: id, title: 't', body: 'b', channelName: 'c'),
      ).thenAnswer((_) async {});
      when(
        () => notifications.schedule(
          id: id,
          title: 't',
          body: 'b',
          channelName: 'c',
          at: DateTime(2027),
        ),
      ).thenAnswer((_) async {});
      when(() => notifications.cancel(any())).thenAnswer((_) async {});
    });

    setUpAll(() => registerFallbackValue(<String>{}));

    test('ids are stable, positive and differ by kind', () {
      expect(id, greaterThanOrEqualTo(0));
      expect(
        id,
        isNot(
          OilReminderRepositoryImpl.notificationId('v1', OilReminderKind.time),
        ),
      );
    });

    test('shows once and remembers the cycle', () async {
      await repository.showOnce(reminder);

      verify(() => local.setVehicleIds({'v1'})).called(1);
      verify(() => local.setShownCycle('v1_distance', 'o2')).called(1);

      when(() => local.getShownCycle('v1_distance'))
          .thenAnswer((_) async => 'o2');
      await repository.showOnce(reminder);

      verify(
        () =>
            notifications.show(id: id, title: 't', body: 'b', channelName: 'c'),
      ).called(1);
    });

    test('schedules and cancels', () async {
      expect(
        await repository.schedule(reminder, DateTime(2027)),
        isA<Success<void>>(),
      );
      await repository.cancel('v1', OilReminderKind.distance);

      verify(() => notifications.cancel(id)).called(1);
    });

    test('retainOnly clears removed vehicles', () async {
      when(local.getVehicleIds).thenAnswer((_) async => {'v1', 'v2'});

      await repository.retainOnly({'v2'});

      verify(() => notifications.cancel(id)).called(1);
      verify(() => local.setShownCycle('v1_distance', null)).called(1);
      verify(() => local.setVehicleIds({'v2'})).called(1);
    });

    test('permissions pass through and exceptions map', () async {
      when(notifications.requestPermission).thenAnswer((_) async => true);
      when(notifications.hasPermission).thenThrow(const CacheException());

      expect((await repository.requestPermission() as Success).data, isTrue);
      expect(
        (await repository.hasPermission() as Err).failure,
        const CacheFailure(),
      );
    });
  });
}
