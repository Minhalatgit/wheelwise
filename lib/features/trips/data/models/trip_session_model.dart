import 'package:equatable/equatable.dart';

import '../../domain/entities/track_point.dart';
import '../../domain/entities/trip_session.dart';

/// The buffered trip's description (its points are stored separately).
final class TripSessionModel extends Equatable {
  const TripSessionModel({
    required this.id,
    required this.userId,
    required this.vehicleId,
    required this.vehicleName,
    required this.startedAt,
    this.endedAt,
  });

  factory TripSessionModel.fromJson(Map<String, dynamic> json) {
    final endedAt = json['ended_at'] as String?;
    return TripSessionModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      vehicleId: json['vehicle_id'] as String,
      vehicleName: json['vehicle_name'] as String,
      startedAt: DateTime.parse(json['started_at'] as String).toUtc(),
      endedAt: endedAt == null ? null : DateTime.parse(endedAt).toUtc(),
    );
  }

  final String id;

  /// Who started it: another account never sees or uploads it.
  final String userId;
  final String vehicleId;
  final String vehicleName;
  final DateTime startedAt;
  final DateTime? endedAt;

  TripSessionModel ended(DateTime at) => TripSessionModel(
    id: id,
    userId: userId,
    vehicleId: vehicleId,
    vehicleName: vehicleName,
    startedAt: startedAt,
    endedAt: at,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'vehicle_id': vehicleId,
    'vehicle_name': vehicleName,
    'started_at': startedAt.toIso8601String(),
    'ended_at': endedAt?.toIso8601String(),
  };

  TripSession toEntity({
    required List<TrackPoint> points,
    required bool isRecording,
  }) => TripSession(
    id: id,
    vehicleId: vehicleId,
    vehicleName: vehicleName,
    startedAt: startedAt,
    endedAt: endedAt,
    points: points,
    isRecording: isRecording,
  );

  @override
  List<Object?> get props => [
    id,
    userId,
    vehicleId,
    vehicleName,
    startedAt,
    endedAt,
  ];
}
