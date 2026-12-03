import 'package:equatable/equatable.dart';

import '../../domain/entities/trip.dart';
import 'polyline_codec.dart';

/// A `trips` row.
final class TripModel extends Equatable {
  const TripModel({
    required this.id,
    required this.vehicleId,
    required this.startedAt,
    required this.endedAt,
    required this.distanceM,
    required this.durationS,
    this.polyline,
    this.startLabel,
    this.endLabel,
  });

  factory TripModel.fromJson(Map<String, dynamic> json) => TripModel(
    id: json['id'] as String,
    vehicleId: json['vehicle_id'] as String,
    startedAt: DateTime.parse(json['started_at'] as String).toUtc(),
    endedAt: DateTime.parse(json['ended_at'] as String).toUtc(),
    distanceM: (json['distance_m'] as num).toInt(),
    durationS: (json['duration_s'] as num).toInt(),
    polyline: json['polyline'] as String?,
    startLabel: json['start_label'] as String?,
    endLabel: json['end_label'] as String?,
  );

  factory TripModel.fromEntity(Trip trip) => TripModel(
    id: trip.id,
    vehicleId: trip.vehicleId,
    startedAt: trip.startedAt.toUtc(),
    endedAt: trip.endedAt.toUtc(),
    distanceM: trip.distanceM,
    durationS: trip.duration.inSeconds,
    polyline: PolylineCodec.encode(trip.route),
    startLabel: trip.startLabel,
    endLabel: trip.endLabel,
  );

  final String id;
  final String vehicleId;
  final DateTime startedAt;
  final DateTime endedAt;
  final int distanceM;
  final int durationS;

  /// `null` when not selected (lists).
  final String? polyline;
  final String? startLabel;
  final String? endLabel;

  /// For inserts. Unlike other tables the `id` is sent: the app creates it
  /// when the trip starts, so a retried upload can't add the trip twice.
  Map<String, dynamic> toJson() => {
    'id': id,
    'vehicle_id': vehicleId,
    'started_at': startedAt.toIso8601String(),
    'ended_at': endedAt.toIso8601String(),
    'distance_m': distanceM,
    'duration_s': durationS,
    'polyline': polyline,
    'start_label': startLabel,
    'end_label': endLabel,
  };

  Trip toEntity() => Trip(
    id: id,
    vehicleId: vehicleId,
    startedAt: startedAt,
    endedAt: endedAt,
    distanceM: distanceM,
    duration: Duration(seconds: durationS),
    route: PolylineCodec.decode(polyline ?? ''),
    startLabel: startLabel,
    endLabel: endLabel,
  );

  @override
  List<Object?> get props => [
    id,
    vehicleId,
    startedAt,
    endedAt,
    distanceM,
    durationS,
    polyline,
    startLabel,
    endLabel,
  ];
}
