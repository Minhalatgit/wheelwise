import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/trips/domain/entities/geo_point.dart';
import 'package:wheelwise/features/trips/domain/entities/trip.dart';
import 'package:wheelwise/features/trips/domain/entities/trip_session.dart';
import 'package:wheelwise/features/trips/domain/usecases/end_trip.dart';

import '../../../../helpers/mocks/trips_mocks.dart';
import '../../trip_test_data.dart';

void main() {
  late MockTripRecorderRepository recorder;
  late MockTripRepository trips;
  late MockPlaceNameRepository places;
  late EndTrip useCase;
  final now = startTime.add(const Duration(minutes: 3));

  setUpAll(() {
    registerFallbackValue(sampleTrip);
    registerFallbackValue(const GeoPoint(0, 0));
    registerFallbackValue(startTime);
  });

  setUp(() {
    recorder = MockTripRecorderRepository();
    trips = MockTripRepository();
    places = MockPlaceNameRepository();
    useCase = EndTrip(recorder, trips, places, clock: () => now);
    when(() => recorder.stop()).thenAnswer((_) async => const Success(null));
    when(() => recorder.markEnded(any()))
        .thenAnswer((_) async => const Success(null));
    when(() => recorder.clear()).thenAnswer((_) async => const Success(null));
    when(() => places.getPlaceName(any()))
        .thenAnswer((_) async => const Success('Clifton'));
    when(() => trips.saveTrip(any()))
        .thenAnswer((_) async => const Success(null));
  });

  void stubSessions(List<TripSession?> sessions) {
    var i = 0;
    when(() => recorder.getSession()).thenAnswer(
      (_) async => Success(sessions[i < sessions.length - 1 ? i++ : i]),
    );
  }

  Future<Result<Trip>> end() => useCase(const NoParams());

  test('stops, saves the trip and deletes the buffer', () async {
    stubSessions([session(), session(isRecording: false, endedAt: now)]);

    final trip = (await end() as Success<Trip>).data;

    expect(trip.id, 't1');
    expect(trip.endedAt, now);
    expect(trip.duration, const Duration(minutes: 3));
    expect(trip.distanceM, 222);
    expect(trip.route, hasLength(3));
    expect(trip.startLabel, 'Clifton');
    verifyInOrder([
      () => recorder.stop(),
      () => recorder.markEnded(now),
      () => trips.saveTrip(trip),
      () => recorder.clear(),
    ]);
  });

  test('an interrupted trip ends at its last reading', () async {
    final last = pointAt(2).time;
    stubSessions([
      session(isRecording: false),
      session(isRecording: false, endedAt: last),
    ]);

    await end();

    verify(() => recorder.markEnded(last)).called(1);
  });

  test('a retried upload keeps the first end time', () async {
    final ended = startTime.add(const Duration(minutes: 1));
    stubSessions([session(isRecording: false, endedAt: ended)]);

    final trip = (await end() as Success<Trip>).data;

    expect(trip.endedAt, ended);
    verifyNever(() => recorder.stop());
    verifyNever(() => recorder.markEnded(any()));
  });

  test('keeps the buffer when saving fails', () async {
    stubSessions([session(), session(isRecording: false, endedAt: now)]);
    when(() => trips.saveTrip(any()))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(await end(), isA<Err<Trip>>());
    verifyNever(() => recorder.clear());
  });

  test('saves without place names when the lookup fails', () async {
    stubSessions([session(), session(isRecording: false, endedAt: now)]);
    when(() => places.getPlaceName(any()))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    final trip = (await end() as Success<Trip>).data;

    expect(trip.startLabel, isNull);
    expect(trip.endLabel, isNull);
  });

  test('a too short trip keeps recording', () async {
    stubSessions([
      session(points: [pointAt(0)]),
    ]);

    final result = await end() as Err<Trip>;

    expect(
      result.failure,
      const ValidationFailure(ValidationReason.tripTooShort),
    );
    verifyNever(() => recorder.stop());
  });

  test('fails without a trip, or when it cannot be read or stopped', () async {
    stubSessions([null]);
    expect((await end() as Err<Trip>).failure, isA<NotFoundFailure>());

    when(() => recorder.getSession())
        .thenAnswer((_) async => const Err(CacheFailure()));
    expect((await end() as Err<Trip>).failure, const CacheFailure());

    stubSessions([session()]);
    when(() => recorder.stop())
        .thenAnswer((_) async => const Err(CacheFailure()));
    expect((await end() as Err<Trip>).failure, const CacheFailure());
    verifyNever(() => trips.saveTrip(any()));
  });
}
