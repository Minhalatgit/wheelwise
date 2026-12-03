import 'package:equatable/equatable.dart';

import 'geo_point.dart';

/// One GPS reading taken while a trip records.
final class TrackPoint extends Equatable {
  const TrackPoint({
    required this.position,
    required this.time,
    required this.accuracyM,
  });

  final GeoPoint position;

  /// UTC.
  final DateTime time;

  /// Radius of uncertainty in metres.
  final double accuracyM;

  @override
  List<Object?> get props => [position, time, accuracyM];
}
