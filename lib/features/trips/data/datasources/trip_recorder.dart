import 'dart:async';
import 'dart:developer';

import '../../domain/entities/trip_accumulator.dart';
import 'location_data_source.dart';
import 'trip_buffer_data_source.dart';

/// Collects GPS readings into the buffer. It runs inside the foreground
/// service's isolate on Android and in the app's isolate on iOS.
class TripRecorder {
  TripRecorder(this._location, this._buffer);

  final LocationDataSource _location;
  final TripBufferDataSource _buffer;

  StreamSubscription<void>? _subscription;
  TripAccumulator _accumulator = TripAccumulator();

  bool get isRecording => _subscription != null;

  /// Distance so far, for the notification.
  double get distanceM => _accumulator.distanceM;

  /// When the last reading arrived since [start], or `null`.
  DateTime? lastReadingAt;

  /// Starts (or restarts) collecting, continuing from the buffered points.
  Future<void> start() async {
    await stop();
    lastReadingAt = null;
    _accumulator = TripAccumulator(
      (await _buffer.readPoints()).map((p) => p.toEntity()),
    );
    // `asyncMap` writes one point at a time, in order.
    _subscription = _location
        .positions()
        .asyncMap((point) async {
          lastReadingAt = DateTime.now();
          await _buffer.appendPoint(point);
          _accumulator.add(point.toEntity());
        })
        .listen(
          null,
          onError: (Object e, StackTrace s) {
            log('Location updates failed', error: e, stackTrace: s);
            stop();
          },
        );
  }

  Future<void> stop() async {
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
  }
}
