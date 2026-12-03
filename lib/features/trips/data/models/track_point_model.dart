import 'package:equatable/equatable.dart';

import '../../domain/entities/geo_point.dart';
import '../../domain/entities/track_point.dart';

/// One line of the on-device point buffer.
final class TrackPointModel extends Equatable {
  const TrackPointModel({
    required this.latitude,
    required this.longitude,
    required this.time,
    required this.accuracyM,
  });

  factory TrackPointModel.fromJson(Map<String, dynamic> json) =>
      TrackPointModel(
        latitude: (json['lat'] as num).toDouble(),
        longitude: (json['lng'] as num).toDouble(),
        time: DateTime.fromMillisecondsSinceEpoch(
          (json['t'] as num).toInt(),
          isUtc: true,
        ),
        accuracyM: (json['acc'] as num).toDouble(),
      );

  final double latitude;
  final double longitude;
  final DateTime time;
  final double accuracyM;

  Map<String, dynamic> toJson() => {
    'lat': latitude,
    'lng': longitude,
    't': time.millisecondsSinceEpoch,
    'acc': accuracyM,
  };

  TrackPoint toEntity() => TrackPoint(
    position: GeoPoint(latitude, longitude),
    time: time,
    accuracyM: accuracyM,
  );

  @override
  List<Object?> get props => [latitude, longitude, time, accuracyM];
}
