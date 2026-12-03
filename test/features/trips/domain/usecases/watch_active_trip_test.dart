import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/trips/domain/entities/active_trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/watch_active_trip.dart';

import '../../../../helpers/mocks/trips_mocks.dart';
import '../../trip_test_data.dart';

void main() {
  test('reads at once and then on every tick until cancelled', () async {
    final repository = MockTripRecorderRepository();
    var reads = 0;
    when(() => repository.getSession()).thenAnswer(
      (_) async => switch (reads++) {
        0 => const Success(null),
        1 => Success(session()),
        _ => const Err(CacheFailure()),
      },
    );
    final watch = WatchActiveTrip(
      repository,
      interval: const Duration(milliseconds: 5),
      clock: () => startTime.add(const Duration(minutes: 1)),
    );

    final values = await watch(const NoParams()).take(3).toList();

    expect((values[0] as Success<ActiveTrip?>).data, isNull);
    expect(
      (values[1] as Success<ActiveTrip?>).data!.duration,
      const Duration(minutes: 1),
    );
    expect(values[2], isA<Err<ActiveTrip?>>());
    final readsAtCancel = reads;
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(reads, readsAtCancel);
  });
}
