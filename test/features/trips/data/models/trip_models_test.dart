import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/trips/data/models/place_model.dart';
import 'package:wheelwise/features/trips/data/models/polyline_codec.dart';
import 'package:wheelwise/features/trips/data/models/track_point_model.dart';
import 'package:wheelwise/features/trips/data/models/trip_model.dart';
import 'package:wheelwise/features/trips/data/models/trip_session_model.dart';
import 'package:wheelwise/features/trips/domain/entities/geo_point.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/$name.json').readAsStringSync())
        as Map<String, dynamic>;

/// The example from Google's polyline documentation.
const _points = [
  GeoPoint(38.5, -120.2),
  GeoPoint(40.7, -120.95),
  GeoPoint(43.252, -126.453),
];

void main() {
  group('PolylineCodec', () {
    const encoded = '_p~iF~ps|U_ulLnnqC_mqNvxq`@';

    test('encodes and decodes the documented example', () {
      expect(PolylineCodec.encode(_points), encoded);
      expect(PolylineCodec.decode(encoded), _points);
      expect(PolylineCodec.decode(''), isEmpty);
    });

    test('rejects a truncated string', () {
      expect(() => PolylineCodec.decode('_p~'), throwsFormatException);
    });
  });

  test('TripModel round trips and maps to an entity', () {
    final json = _fixture('trip');
    final model = TripModel.fromJson(json);
    final trip = model.toEntity();

    expect(model.toJson(), json);
    expect(trip.route, _points);
    expect(trip.duration, const Duration(minutes: 24));
    expect(trip.distanceKm, 12.4);
    expect(TripModel.fromEntity(trip), model);
  });

  test('TripModel from a list row has no route', () {
    final json = _fixture('trip')..remove('polyline');

    expect(TripModel.fromJson(json).toEntity().route, isEmpty);
  });

  test('TripSessionModel round trips, ends and maps to an entity', () {
    final json = _fixture('trip_session');
    final model = TripSessionModel.fromJson(json);
    final end = DateTime.utc(2026, 12, 3, 5);

    expect(model.toJson(), json);
    expect(TripSessionModel.fromJson(model.ended(end).toJson()).endedAt, end);
    final session = model.toEntity(points: const [], isRecording: true);
    expect(session.vehicleName, 'Toyota Corolla');
    expect(session.isRecording, isTrue);
  });

  test('TrackPointModel round trips and maps to an entity', () {
    final json = _fixture('track_point');
    final model = TrackPointModel.fromJson(json);

    expect(model.toJson(), json);
    expect(model.toEntity().position, const GeoPoint(24.8, 67.03));
    expect(model.toEntity().time.isUtc, isTrue);
  });

  test('PlaceModel picks the most local name', () {
    expect(
      const PlaceModel(subLocality: 'Clifton', locality: 'Karachi').toEntity(),
      'Clifton',
    );
    expect(
      const PlaceModel(subLocality: ' ', locality: 'Karachi').toEntity(),
      'Karachi',
    );
    expect(const PlaceModel().toEntity(), isNull);
  });
}
