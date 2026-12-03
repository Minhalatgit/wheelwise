import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/oil_change/data/datasources/local_notification_data_source.dart';
import 'package:wheelwise/features/oil_change/data/datasources/oil_reminder_local_data_source.dart';

import '../../../../helpers/mocks/oil_change_mocks.dart';

void main() {
  group('OilReminderLocalDataSourceImpl', () {
    late MockSharedPreferencesAsync preferences;
    late OilReminderLocalDataSourceImpl source;

    setUp(() {
      preferences = MockSharedPreferencesAsync();
      source = OilReminderLocalDataSourceImpl(preferences);
    });

    test('reads and writes cycles and vehicle ids', () async {
      when(() => preferences.getString('oil_reminder_cycle_k'))
          .thenAnswer((_) async => 'c');
      when(() => preferences.setString('oil_reminder_cycle_k', 'd'))
          .thenAnswer((_) async {});
      when(() => preferences.remove('oil_reminder_cycle_k'))
          .thenAnswer((_) async {});
      when(() => preferences.getStringList('oil_reminder_vehicles'))
          .thenAnswer((_) async => null);
      when(() => preferences.setStringList('oil_reminder_vehicles', ['v1']))
          .thenAnswer((_) async {});

      expect(await source.getShownCycle('k'), 'c');
      await source.setShownCycle('k', 'd');
      await source.setShownCycle('k', null);
      expect(await source.getVehicleIds(), isEmpty);
      await source.setVehicleIds({'v1'});

      verify(() => preferences.remove('oil_reminder_cycle_k')).called(1);
    });

    test('wraps errors in CacheException', () {
      when(() => preferences.getString(any())).thenThrow(StateError('x'));

      expect(source.getShownCycle('k'), throwsA(isA<CacheException>()));
    });
  });

  group('LocalNotificationDataSourceImpl', () {
    late MockNotificationsPlugin plugin;
    late LocalNotificationDataSourceImpl source;

    setUpAll(() {
      registerFallbackValue(const InitializationSettings());
    });

    setUp(() {
      plugin = MockNotificationsPlugin();
      source = LocalNotificationDataSourceImpl(
        plugin,
        timeZoneName: () async => 'Asia/Karachi',
      );
      when(() => plugin.initialize(settings: any(named: 'settings')))
          .thenAnswer((_) async => true);
      when(() => plugin.cancel(id: 1)).thenAnswer((_) async {});
    });

    test('initializes once', () async {
      await source.cancel(1);
      await source.cancel(1);

      verify(() => plugin.initialize(settings: any(named: 'settings')))
          .called(1);
    });

    test('maps platform errors to CacheException', () {
      when(() => plugin.cancel(id: 2)).thenThrow(PlatformException(code: 'x'));

      expect(source.cancel(2), throwsA(isA<CacheException>()));
    });
  });
}
