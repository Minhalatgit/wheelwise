import 'package:equatable/equatable.dart';

import 'track_point.dart';

/// The trip being recorded, as buffered on the device until it is uploaded.
final class TripSession extends Equatable {
  const TripSession({
    required this.id,
    required this.vehicleId,
    required this.vehicleName,
    required this.startedAt,
    this.endedAt,
    this.points = const [],
    this.isRecording = false,
  });

  /// The id the saved trip will have, so a retried upload can't duplicate it.
  final String id;
  final String vehicleId;
  final String vehicleName;

  /// UTC.
  final DateTime startedAt;

  /// Set once the user ended the trip and only the upload is left.
  final DateTime? endedAt;
  final List<TrackPoint> points;

  /// Whether GPS readings are being collected right now.
  final bool isRecording;

  @override
  List<Object?> get props => [
    id,
    vehicleId,
    vehicleName,
    startedAt,
    endedAt,
    points,
    isRecording,
  ];
}
