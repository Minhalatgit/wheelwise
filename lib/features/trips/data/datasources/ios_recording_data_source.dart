import '../../../../core/error/exceptions.dart';
import '../../../oil_change/data/datasources/local_notification_data_source.dart';
import '../../domain/entities/trip_notification_texts.dart';
import 'recording_service_data_source.dart';
import 'trip_recorder.dart';

/// iOS: the app's own location updates continue in the background (location
/// background mode). A force-quit stops them. The notification is posted once
/// and not updated, because each update would alert again.
final class IosRecordingDataSource implements RecordingServiceDataSource {
  IosRecordingDataSource(this._recorder, this._notifications, this._texts);

  final TripRecorder _recorder;
  final LocalNotificationDataSource _notifications;
  final TripNotificationTexts _texts;

  static const _notificationId = 4101;

  @override
  Future<bool> isRunning() async => _recorder.isRecording;

  @override
  Future<void> start({required String vehicleName}) async {
    await _recorder.start();
    // The notification is extra; recording goes on without it.
    try {
      if (await _notifications.hasPermission()) {
        await _notifications.show(
          id: _notificationId,
          title: _texts.title,
          body: vehicleName,
          channelName: _texts.channelName,
        );
      }
    } on CacheException {
      return;
    }
  }

  @override
  Future<void> stop() async {
    await _recorder.stop();
    try {
      await _notifications.cancel(_notificationId);
    } on CacheException {
      return;
    }
  }

  @override
  Future<bool> requestNotificationPermission() =>
      _notifications.requestPermission();
}
