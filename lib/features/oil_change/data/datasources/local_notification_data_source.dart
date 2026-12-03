import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/error/exceptions.dart';

/// The device's local notifications. Errors are [CacheException]s.
abstract interface class LocalNotificationDataSource {
  Future<bool> requestPermission();

  Future<bool> hasPermission();

  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String channelName,
  });

  /// [at] is device local time and must be in the future.
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required String channelName,
    required DateTime at,
  });

  Future<void> cancel(int id);
}

final class LocalNotificationDataSourceImpl
    implements LocalNotificationDataSource {
  LocalNotificationDataSourceImpl(
    this._plugin, {
    this._timeZoneName = _deviceTimeZone,
  });

  final FlutterLocalNotificationsPlugin _plugin;
  final Future<String> Function() _timeZoneName;

  static const _channelId = 'oil_change';

  Future<void>? _initialized;
  tz.Location? _location;

  static Future<String> _deviceTimeZone() async =>
      (await FlutterTimezone.getLocalTimezone()).identifier;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  /// Permission is not requested here: only when a reminder is turned on.
  Future<void> _initialize() => _initialized ??= _plugin
      .initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      )
      .then<void>((_) {});

  @override
  Future<bool> requestPermission() => _guard(() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _android?.requestNotificationsPermission() ?? false;
    }
    return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
  });

  @override
  Future<bool> hasPermission() => _guard(() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _android?.areNotificationsEnabled() ?? false;
    }
    return (await _ios?.checkPermissions())?.isEnabled ?? false;
  });

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String channelName,
  }) => _guard(
    () => _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details(channelName),
    ),
  );

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required String channelName,
    required DateTime at,
  }) => _guard(() async {
    final location = _location ??= await _loadLocation();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime(
        location,
        at.year,
        at.month,
        at.day,
        at.hour,
        at.minute,
      ),
      notificationDetails: _details(channelName),
      // A reminder may arrive a little late; no exact-alarm permission.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  });

  @override
  Future<void> cancel(int id) => _guard(() => _plugin.cancel(id: id));

  Future<tz.Location> _loadLocation() async {
    tz_data.initializeTimeZones();
    return tz.getLocation(await _timeZoneName());
  }

  NotificationDetails _details(String channelName) => NotificationDetails(
    android: AndroidNotificationDetails(_channelId, channelName),
    iOS: const DarwinNotificationDetails(),
  );

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      await _initialize();
      return await action();
    } on PlatformException catch (e) {
      _initialized = null;
      throw CacheException(e.toString());
    } on MissingPluginException catch (e) {
      _initialized = null;
      throw CacheException(e.toString());
    } on tz.LocationNotFoundException catch (e) {
      throw CacheException(e.toString());
    }
  }
}
