import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/oil_change/data/datasources/local_notification_data_source.dart';
import 'package:wheelwise/features/trips/data/datasources/ios_recording_data_source.dart';
import 'package:wheelwise/features/trips/data/datasources/place_name_data_source.dart';
import 'package:wheelwise/features/trips/data/datasources/trip_recorder.dart';
import 'package:wheelwise/features/trips/data/models/track_point_model.dart';
import 'package:wheelwise/features/trips/domain/entities/trip_notification_texts.dart';

import '../../../../helpers/mocks/trips_mocks.dart';

class _MockNotifications extends Mock implements LocalNotificationDataSource {}

class _MockTexts extends Mock implements TripNotificationTexts {}

TrackPointModel _point(int step) => TrackPointModel(
  latitude: 24 + step * 0.001,
  longitude: 67,
  time: DateTime.utc(2026, 12, 3, 4, 0, step * 10),
  accuracyM: 5,
);

void main() {
  setUpAll(() => registerFallbackValue(_point(0)));

  group('TripRecorder', () {
    late MockLocationDataSource location;
    late MockTripBufferDataSource buffer;
    late StreamController<TrackPointModel> positions;
    late TripRecorder recorder;

    setUp(() {
      location = MockLocationDataSource();
      buffer = MockTripBufferDataSource();
      positions = StreamController<TrackPointModel>();
      recorder = TripRecorder(location, buffer);
      when(() => location.positions()).thenAnswer((_) => positions.stream);
      when(() => buffer.readPoints()).thenAnswer((_) async => [_point(0)]);
      when(() => buffer.appendPoint(any())).thenAnswer((_) async {});
    });

    test('buffers readings and continues the distance', () async {
      await recorder.start();
      positions.add(_point(1));
      await pumpEventQueue();

      expect(recorder.isRecording, isTrue);
      expect(recorder.lastReadingAt, isNotNull);
      expect(recorder.distanceM, closeTo(111, 1));
      verify(() => buffer.appendPoint(_point(1))).called(1);

      await recorder.stop();
      expect(recorder.isRecording, isFalse);
      expect(positions.hasListener, isFalse);
    });

    test('stops when location updates fail', () async {
      await recorder.start();
      positions.addError(Exception('revoked'));
      await pumpEventQueue();

      expect(recorder.isRecording, isFalse);
    });
  });

  group('IosRecordingDataSource', () {
    late MockTripRecorder recorder;
    late _MockNotifications notifications;
    late IosRecordingDataSource dataSource;

    setUp(() {
      recorder = MockTripRecorder();
      notifications = _MockNotifications();
      final texts = _MockTexts();
      when(() => texts.title).thenReturn('Recording trip');
      when(() => texts.channelName).thenReturn('Trips');
      dataSource = IosRecordingDataSource(recorder, notifications, texts);
      when(() => recorder.start()).thenAnswer((_) async {});
      when(() => recorder.stop()).thenAnswer((_) async {});
      when(() => recorder.isRecording).thenReturn(true);
      when(() => notifications.cancel(any())).thenAnswer((_) async {});
      when(() => notifications.hasPermission()).thenAnswer((_) async => true);
      when(
        () => notifications.show(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          channelName: any(named: 'channelName'),
        ),
      ).thenAnswer((_) async {});
    });

    test('records and shows the notification once', () async {
      await dataSource.start(vehicleName: 'Corolla');

      verify(() => recorder.start()).called(1);
      verify(
        () => notifications.show(
          id: any(named: 'id'),
          title: 'Recording trip',
          body: 'Corolla',
          channelName: 'Trips',
        ),
      ).called(1);
      expect(await dataSource.isRunning(), isTrue);
    });

    test('a notification failure does not stop recording', () async {
      when(() => notifications.hasPermission())
          .thenThrow(const CacheException());
      when(() => notifications.cancel(any())).thenThrow(const CacheException());

      await dataSource.start(vehicleName: 'Corolla');
      await dataSource.stop();

      verify(() => recorder.stop()).called(1);
    });

    test('asks for notification permission', () async {
      when(() => notifications.requestPermission())
          .thenAnswer((_) async => false);

      expect(await dataSource.requestNotificationPermission(), isFalse);
    });
  });

  group('PlaceNameDataSource', () {
    test('returns the first place', () async {
      final dataSource = PlaceNameDataSourceImpl(
        (_, _) async => [const Placemark(subLocality: 'Clifton')],
      );

      expect((await dataSource.getPlace(1, 2))?.toEntity(), 'Clifton');
    });

    test('returns null when there is none', () async {
      final dataSource = PlaceNameDataSourceImpl((_, _) async => []);

      expect(await dataSource.getPlace(1, 2), isNull);
    });

    test('errors and timeouts become NetworkException', () async {
      for (final dataSource in [
        PlaceNameDataSourceImpl((_, _) async => throw Exception('offline')),
        PlaceNameDataSourceImpl(
          (_, _) => Completer<List<Placemark>>().future,
          timeout: const Duration(milliseconds: 5),
        ),
      ]) {
        await expectLater(
          dataSource.getPlace(1, 2),
          throwsA(isA<NetworkException>()),
        );
      }
    });
  });
}
