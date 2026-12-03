import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/trips/data/datasources/trip_buffer_data_source.dart';
import 'package:wheelwise/features/trips/data/models/track_point_model.dart';
import 'package:wheelwise/features/trips/data/models/trip_session_model.dart';

TrackPointModel _point(int i) => TrackPointModel(
  latitude: 24.0 + i,
  longitude: 67,
  time: DateTime.utc(2026, 12, 3, 4, i),
  accuracyM: 5,
);

void main() {
  late Directory directory;
  late TripBufferDataSource dataSource;
  final session = TripSessionModel(
    id: 't1',
    userId: 'u1',
    vehicleId: 'v1',
    vehicleName: 'Corolla',
    startedAt: DateTime.utc(2026, 12, 3),
  );

  TripBufferDataSource open() =>
      TripBufferDataSourceImpl(() async => directory);

  setUp(() {
    directory = Directory.systemTemp.createTempSync('trip_buffer');
    dataSource = open();
  });

  tearDown(() => directory.deleteSync(recursive: true));

  File pointsFile() => File('${directory.path}/active_trip_points.jsonl');

  test('is empty without files', () async {
    expect(await dataSource.readSession(), isNull);
    expect(await dataSource.readPoints(), isEmpty);
  });

  test('keeps the trip across a new instance (app killed)', () async {
    await dataSource.writeSession(session);
    await dataSource.appendPoint(_point(1));
    await dataSource.appendPoint(_point(2));

    final reopened = open();

    expect(await reopened.readSession(), session);
    expect(await reopened.readPoints(), [_point(1), _point(2)]);
  });

  test('reads points written later by another instance', () async {
    final writer = open();
    await writer.appendPoint(_point(1));
    expect(await dataSource.readPoints(), [_point(1)]);

    await writer.appendPoint(_point(2));

    expect(await dataSource.readPoints(), [_point(1), _point(2)]);
  });

  test('skips a half written or damaged line', () async {
    await dataSource.appendPoint(_point(1));
    pointsFile().writeAsStringSync('garbage\n{"lat": 2', mode: FileMode.append);

    expect(await dataSource.readPoints(), [_point(1)]);
  });

  test('forgets cached points when another instance starts over', () async {
    final other = open();
    await other.appendPoint(_point(1));
    expect(await dataSource.readPoints(), [_point(1)]);

    await other.clear();
    await other.appendPoint(_point(2));
    await other.appendPoint(_point(3));

    expect(await dataSource.readPoints(), [_point(2), _point(3)]);
  });

  test('clear deletes everything', () async {
    await dataSource.writeSession(session);
    await dataSource.appendPoint(_point(1));

    await dataSource.clear();

    expect(await dataSource.readSession(), isNull);
    expect(await dataSource.readPoints(), isEmpty);
  });

  test('a damaged description counts as no trip', () async {
    File('${directory.path}/active_trip.json').writeAsStringSync('{"id": 1');

    expect(await dataSource.readSession(), isNull);
  });

  test('file errors become CacheException', () async {
    final broken = TripBufferDataSourceImpl(
      () async => Directory('${directory.path}/missing/deeper'),
    );

    await expectLater(
      broken.writeSession(session),
      throwsA(isA<CacheException>()),
    );
  });
}
