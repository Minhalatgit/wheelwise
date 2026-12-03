import 'package:equatable/equatable.dart';

import 'geo_point.dart';
import 'trip_accumulator.dart';
import 'trip_session.dart';

enum ActiveTripStatus {
  recording,

  /// Recording stopped without the user ending the trip (e.g. the app was
  /// force-quit).
  interrupted,

  /// Ended, but not uploaded yet.
  unsaved,
}

/// The live figures of the trip that hasn't been saved yet.
final class ActiveTrip extends Equatable {
  const ActiveTrip({
    required this.vehicleName,
    required this.status,
    required this.distanceM,
    required this.duration,
    required this.route,
  });

  /// An interrupted or ended trip stops counting at its end, not at [now].
  factory ActiveTrip.of(TripSession session, DateTime now) {
    final accumulator = TripAccumulator(session.points);
    final status = session.endedAt != null
        ? ActiveTripStatus.unsaved
        : session.isRecording
        ? ActiveTripStatus.recording
        : ActiveTripStatus.interrupted;
    final end = switch (status) {
      ActiveTripStatus.recording => now,
      ActiveTripStatus.interrupted =>
        session.points.lastOrNull?.time ?? session.startedAt,
      ActiveTripStatus.unsaved => session.endedAt!,
    };
    final duration = end.difference(session.startedAt);
    return ActiveTrip(
      vehicleName: session.vehicleName,
      status: status,
      distanceM: accumulator.distanceM,
      duration: duration.isNegative ? Duration.zero : duration,
      route: accumulator.route,
    );
  }

  final String vehicleName;
  final ActiveTripStatus status;
  final double distanceM;
  final Duration duration;
  final List<GeoPoint> route;

  double get distanceKm => distanceM / 1000;

  double get averageSpeedKmh =>
      duration.inSeconds <= 0 ? 0 : distanceM / duration.inSeconds * 3.6;

  @override
  List<Object?> get props => [vehicleName, status, distanceM, duration, route];
}
