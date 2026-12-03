import 'dart:developer';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';

import '../features/trips/data/datasources/location_data_source.dart';
import '../features/trips/data/datasources/trip_buffer_data_source.dart';
import '../features/trips/data/datasources/trip_recorder.dart';
import '../features/trips/presentation/widgets/localized_trip_notification_texts.dart';

/// What the main isolate receives when the recording notification is tapped.
const String openLiveTripMessage = 'open_live_trip';

/// Entry point of the Android foreground service's isolate. It is its own
/// composition root: nothing from the app's isolate is shared with it.
@pragma('vm:entry-point')
void tripRecordingCallback() {
  WidgetsFlutterBinding.ensureInitialized();
  final buffer = TripBufferDataSourceImpl(getApplicationSupportDirectory);
  FlutterForegroundTask.setTaskHandler(
    _TripTaskHandler(
      buffer,
      TripRecorder(LocationDataSourceImpl(GeolocatorPlatform.instance), buffer),
    ),
  );
}

class _TripTaskHandler extends TaskHandler {
  _TripTaskHandler(this._buffer, this._recorder);

  /// The location plugin may not be ready right after the service starts, so
  /// a subscription without any reading is made again.
  static const _resubscribeAfter = Duration(seconds: 20);

  final TripBufferDataSourceImpl _buffer;
  final TripRecorder _recorder;
  final _texts = LocalizedTripNotificationTexts(
    () => PlatformDispatcher.instance.locale,
  );

  DateTime? _startedAt;
  DateTime _subscribedAt = DateTime.now();
  String _vehicleName = '';

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) =>
      _guard(() async {
        final session = await _buffer.readSession();
        if (session == null || session.endedAt != null) {
          await FlutterForegroundTask.stopService();
          return;
        }
        _startedAt = session.startedAt;
        _vehicleName = session.vehicleName;
        await _subscribe();
      });

  Future<void> _subscribe() {
    _subscribedAt = DateTime.now();
    return _recorder.start();
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    final startedAt = _startedAt;
    if (startedAt == null) return;
    _guard(() async {
      if (_recorder.lastReadingAt == null &&
          DateTime.now().difference(_subscribedAt) > _resubscribeAfter) {
        await _subscribe();
      }
      await FlutterForegroundTask.updateService(
        notificationTitle: _texts.title,
        notificationText: _texts.progress(
          distanceM: _recorder.distanceM,
          duration: DateTime.now().toUtc().difference(startedAt),
          vehicleName: _vehicleName,
        ),
      );
    });
  }

  @override
  void onNotificationPressed() =>
      FlutterForegroundTask.sendDataToMain(openLiveTripMessage);

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) =>
      _guard(_recorder.stop);

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Exception catch (e, s) {
      log('Trip recording task failed', error: e, stackTrace: s);
    }
  }
}
