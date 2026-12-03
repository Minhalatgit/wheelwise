import 'dart:math';

import 'geo_point.dart';
import 'track_point.dart';

/// Turns raw GPS readings into a route and a distance, ignoring noise.
///
/// A reading is dropped when it is too inaccurate, hasn't moved far enough
/// from the last kept one (a parked car "wanders"), or would need an
/// impossible speed to reach.
class TripAccumulator {
  TripAccumulator([Iterable<TrackPoint> points = const []]) {
    points.forEach(add);
  }

  static const double maxAccuracyM = 50;
  static const double minMoveM = 8;

  /// About 250 km/h.
  static const double maxSpeedMps = 70;

  final List<GeoPoint> _route = [];
  TrackPoint? _last;
  double _distanceM = 0;

  List<GeoPoint> get route => List.unmodifiable(_route);

  double get distanceM => _distanceM;

  void add(TrackPoint point) {
    if (point.accuracyM > maxAccuracyM) return;
    final last = _last;
    if (last != null) {
      final moved = distanceBetween(last.position, point.position);
      if (moved < minMoveM) return;
      final seconds = point.time.difference(last.time).inMilliseconds / 1000;
      if (seconds <= 0 || moved / seconds > maxSpeedMps) return;
      _distanceM += moved;
    }
    _last = point;
    _route.add(point.position);
  }

  /// Great-circle (haversine) distance in metres.
  static double distanceBetween(GeoPoint a, GeoPoint b) {
    const earthRadiusM = 6371000.0;
    double radians(double degrees) => degrees * pi / 180;
    final dLat = radians(b.latitude - a.latitude);
    final dLng = radians(b.longitude - a.longitude);
    final h =
        pow(sin(dLat / 2), 2) +
        cos(radians(a.latitude)) *
            cos(radians(b.latitude)) *
            pow(sin(dLng / 2), 2);
    return 2 * earthRadiusM * asin(min(1, sqrt(h)));
  }
}
