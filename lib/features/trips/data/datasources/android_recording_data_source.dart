import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import '../../../../core/error/exceptions.dart';
import '../../domain/entities/trip_notification_texts.dart';
import 'recording_service_data_source.dart';

/// Android: a location foreground service whose own isolate records, so it
/// carries on when the app is swiped away. A thin wrapper over the plugin's
/// static API.
final class AndroidRecordingDataSource implements RecordingServiceDataSource {
  AndroidRecordingDataSource(
    this._texts, {
    required this.taskCallback,
    required this.openRoute,
  });

  final TripNotificationTexts _texts;

  /// The top-level function that runs in the service's isolate.
  final void Function() taskCallback;

  /// Where tapping the notification leads when the app has to start.
  final String openRoute;

  static const _serviceId = 4101;
  static const _channelId = 'trip_recording';

  @override
  Future<bool> isRunning() =>
      _guard(() => FlutterForegroundTask.isRunningService);

  @override
  Future<void> start({required String vehicleName}) => _guard(() async {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: _channelId,
        channelName: _texts.channelName,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        allowWakeLock: true,
      ),
    );
    if (await FlutterForegroundTask.isRunningService) return;
    final result = await FlutterForegroundTask.startService(
      serviceId: _serviceId,
      serviceTypes: [ForegroundServiceTypes.location],
      notificationTitle: _texts.title,
      notificationText: _texts.progress(
        distanceM: 0,
        duration: Duration.zero,
        vehicleName: vehicleName,
      ),
      notificationInitialRoute: openRoute,
      callback: taskCallback,
    );
    if (result case ServiceRequestFailure(:final error)) {
      throw CacheException('Could not start the trip service: $error');
    }
  });

  @override
  Future<void> stop() => _guard(() async {
    if (!await FlutterForegroundTask.isRunningService) return;
    final result = await FlutterForegroundTask.stopService();
    if (result case ServiceRequestFailure(:final error)) {
      throw CacheException('Could not stop the trip service: $error');
    }
  });

  @override
  Future<bool> requestNotificationPermission() => _guard(() async {
    var permission = await FlutterForegroundTask.checkNotificationPermission();
    if (permission == NotificationPermission.denied) {
      permission = await FlutterForegroundTask.requestNotificationPermission();
    }
    return permission == NotificationPermission.granted;
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException catch (e) {
      throw CacheException(e.toString());
    } on MissingPluginException catch (e) {
      throw CacheException(e.toString());
    }
  }
}
