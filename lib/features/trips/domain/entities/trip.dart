import 'package:equatable/equatable.dart';

import 'geo_point.dart';

/// A saved trip.
final class Trip extends Equatable {
  const Trip({
    required this.id,
    required this.vehicleId,
    required this.startedAt,
    required this.endedAt,
    required this.distanceM,
    required this.duration,
    this.route = const [],
    this.startLabel,
    this.endLabel,
  });

  final String id;
  final String vehicleId;

  /// UTC.
  final DateTime startedAt;

  /// UTC.
  final DateTime endedAt;
  final int distanceM;
  final Duration duration;

  /// Empty in lists: only a single trip is loaded with its route.
  final List<GeoPoint> route;

  /// Place names; `null` when they couldn't be looked up.
  final String? startLabel;
  final String? endLabel;

  double get distanceKm => distanceM / 1000;

  double get averageSpeedKmh =>
      duration.inSeconds <= 0 ? 0 : distanceM / duration.inSeconds * 3.6;

  @override
  List<Object?> get props => [
    id,
    vehicleId,
    startedAt,
    endedAt,
    distanceM,
    duration,
    route,
    startLabel,
    endLabel,
  ];
}
