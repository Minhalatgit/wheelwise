import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/trips/domain/entities/active_trip.dart';
import 'package:wheelwise/features/trips/domain/entities/geo_point.dart';
import 'package:wheelwise/features/trips/domain/entities/trip_accumulator.dart';

import '../../trip_test_data.dart';

void main() {
  group('TripAccumulator', () {
    test('measures the distance between readings', () {
      final result = TripAccumulator([pointAt(0), pointAt(1), pointAt(2)]);

      expect(result.distanceM, closeTo(222.4, 1));
      expect(result.route, hasLength(3));
    });

    test('ignores inaccurate, jittering and impossible readings', () {
      final result = TripAccumulator([
        pointAt(0),
        pointAt(1, accuracy: 80),
        // Barely moved.
        pointAt(0, seconds: 5),
        // 1.1 km in one second.
        pointAt(10, seconds: 1),
      ]);

      expect(result.distanceM, 0);
      expect(result.route, [const GeoPoint(24.8, 67.03)]);
    });
  });

  group('ActiveTrip.of', () {
    final now = startTime.add(const Duration(minutes: 5));

    test('counts up to now while recording', () {
      final trip = ActiveTrip.of(session(), now);

      expect(trip.status, ActiveTripStatus.recording);
      expect(trip.duration, const Duration(minutes: 5));
      expect(trip.averageSpeedKmh, closeTo(2.67, 0.1));
    });

    test('an interrupted trip stops at its last reading', () {
      final trip = ActiveTrip.of(session(isRecording: false), now);

      expect(trip.status, ActiveTripStatus.interrupted);
      expect(trip.duration, const Duration(seconds: 20));
    });

    test('an ended trip stops at its end', () {
      final trip = ActiveTrip.of(
        session(
          isRecording: false,
          endedAt: startTime.add(const Duration(minutes: 2)),
        ),
        now,
      );

      expect(trip.status, ActiveTripStatus.unsaved);
      expect(trip.duration, const Duration(minutes: 2));
    });
  });
}
