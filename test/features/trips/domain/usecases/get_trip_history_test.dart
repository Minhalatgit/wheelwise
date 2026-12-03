import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/trips/domain/entities/trip.dart';
import 'package:wheelwise/features/trips/domain/entities/trip_history.dart';
import 'package:wheelwise/features/trips/domain/usecases/get_trip_history.dart';

import '../../../../helpers/mocks/trips_mocks.dart';

Trip _trip(String id, DateTime local) => Trip(
  id: id,
  vehicleId: 'v1',
  startedAt: local.toUtc(),
  endedAt: local.toUtc(),
  distanceM: 1000,
  duration: const Duration(minutes: 10),
);

void main() {
  late MockTripRepository repository;
  late GetTripHistory useCase;

  setUp(() {
    repository = MockTripRepository();
    // A Thursday.
    useCase = GetTripHistory(
      repository,
      clock: () => DateTime(2026, 12, 3, 12),
    );
  });

  test('groups by day and totals the week from Monday', () async {
    final trips = [
      _trip('a', DateTime(2026, 12, 3, 9)),
      _trip('b', DateTime(2026, 12, 3, 8)),
      _trip('c', DateTime(2026, 11, 30, 0, 5)),
      _trip('d', DateTime(2026, 11, 29, 23)),
    ];
    when(() => repository.getTrips('v1'))
        .thenAnswer((_) async => Success(trips));

    final history = (await useCase('v1') as Success<TripHistory>).data;

    expect(history.days.map((d) => d.date), [
      DateTime(2026, 12, 3),
      DateTime(2026, 11, 30),
      DateTime(2026, 11, 29),
    ]);
    expect(history.days.first.trips, hasLength(2));
    expect(history.weekTrips, 3);
    expect(history.weekDistanceM, 3000);
    expect(history.weekDuration, const Duration(minutes: 30));
  });

  test('passes failures through', () async {
    when(() => repository.getTrips('v1'))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(await useCase('v1'), isA<Err<TripHistory>>());
  });
}
