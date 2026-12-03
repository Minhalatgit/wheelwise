import 'package:wheelwise/features/trips/domain/entities/active_trip.dart';
import 'package:wheelwise/features/trips/domain/entities/geo_point.dart';
import 'package:wheelwise/features/trips/domain/entities/track_point.dart';
import 'package:wheelwise/features/trips/domain/entities/trip.dart';
import 'package:wheelwise/features/trips/domain/entities/trip_history.dart';
import 'package:wheelwise/features/trips/domain/entities/trip_session.dart';

final startTime = DateTime.utc(2026, 12, 3, 4, 10);

/// About 111 m north per [step].
TrackPoint pointAt(int step, {int? seconds, double accuracy = 5}) => TrackPoint(
  position: GeoPoint(24.8 + step * 0.001, 67.03),
  time: startTime.add(Duration(seconds: seconds ?? step * 10)),
  accuracyM: accuracy,
);

TripSession session({
  List<TrackPoint>? points,
  bool isRecording = true,
  DateTime? endedAt,
}) => TripSession(
  id: 't1',
  vehicleId: 'v1',
  vehicleName: 'Toyota Corolla',
  startedAt: startTime,
  endedAt: endedAt,
  points: points ?? [pointAt(0), pointAt(1), pointAt(2)],
  isRecording: isRecording,
);

final sampleTrip = Trip(
  id: 't1',
  vehicleId: 'v1',
  startedAt: startTime,
  endedAt: startTime.add(const Duration(minutes: 24)),
  distanceM: 12400,
  duration: const Duration(minutes: 24),
  route: const [GeoPoint(24.8, 67.03), GeoPoint(24.81, 67.04)],
  startLabel: 'Clifton',
  endLabel: 'DHA Phase 6',
);

ActiveTrip activeTrip({ActiveTripStatus status = ActiveTripStatus.recording}) =>
    ActiveTrip(
      vehicleName: 'Toyota Corolla',
      status: status,
      distanceM: 12400,
      duration: const Duration(minutes: 24),
      route: const [GeoPoint(24.8, 67.03)],
    );

final sampleHistory = TripHistory(
  days: [
    TripDay(DateTime(2026, 12, 3), [sampleTrip]),
  ],
  weekTrips: 18,
  weekDistanceM: 214000,
  weekDuration: const Duration(hours: 7, minutes: 40),
);

const emptyHistory = TripHistory(
  days: [],
  weekTrips: 0,
  weekDistanceM: 0,
  weekDuration: Duration.zero,
);
