import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/trips/domain/usecases/start_trip.dart';

import '../../../../helpers/mocks/trips_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../trip_test_data.dart';

void main() {
  late MockTripRecorderRepository recorder;
  late MockWatchDefaultVehicle watch;
  late StartTrip useCase;

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() {
    recorder = MockTripRecorderRepository();
    watch = MockWatchDefaultVehicle();
    useCase = StartTrip(recorder, watch, clock: () => startTime);
    when(() => recorder.getSession())
        .thenAnswer((_) async => const Success(null));
    when(() => recorder.requestNotificationPermission())
        .thenAnswer((_) async => const Success(false));
    when(
      () => recorder.start(
        vehicleId: 'v1',
        vehicleName: 'Toyota Corolla',
        startedAt: startTime,
      ),
    ).thenAnswer((_) async => const Success(null));
    when(() => watch(any())).thenAnswer((_) => Stream.value(Success(corolla)));
  });

  test('starts for the default vehicle, even without notifications', () async {
    expect(await useCase(const NoParams()), isA<Success<void>>());

    verifyInOrder([
      () => recorder.requestNotificationPermission(),
      () => recorder.start(
        vehicleId: 'v1',
        vehicleName: 'Toyota Corolla',
        startedAt: startTime,
      ),
    ]);
  });

  test('keeps a trip that is already running', () async {
    when(() => recorder.getSession())
        .thenAnswer((_) async => Success(session()));

    expect(await useCase(const NoParams()), isA<Success<void>>());
    verifyNever(() => recorder.requestNotificationPermission());
  });

  test('needs a vehicle', () async {
    when(() => watch(any()))
        .thenAnswer((_) => Stream.value(const Success(null)));

    final result = await useCase(const NoParams()) as Err<void>;

    expect(result.failure, const ValidationFailure(ValidationReason.noVehicle));
  });

  test('passes failures through', () async {
    when(() => watch(any()))
        .thenAnswer((_) => Stream.value(const Err(NetworkFailure())));
    expect(
      (await useCase(const NoParams()) as Err<void>).failure,
      const NetworkFailure(),
    );

    when(() => recorder.getSession())
        .thenAnswer((_) async => const Err(CacheFailure()));
    expect(
      (await useCase(const NoParams()) as Err<void>).failure,
      const CacheFailure(),
    );
  });
}
