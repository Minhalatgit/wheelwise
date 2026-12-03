import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/trips/domain/entities/active_trip.dart';
import 'package:wheelwise/features/trips/domain/entities/location_access.dart';
import 'package:wheelwise/features/trips/domain/entities/trip.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_recording_bloc.dart';

import '../../../../helpers/mocks/trips_mocks.dart';
import '../../trip_test_data.dart';

void main() {
  const none = NoParams();
  const ok = Success<void>(null);
  late MockWatchActiveTrip watch;
  late MockStartTrip start;
  late MockEndTrip end;
  late MockResumeTrip resume;
  late MockDiscardTrip discard;
  late MockStopTripRecording stop;
  late MockGetLocationAccess getAccess;
  late MockRequestLocationAccess requestAccess;
  late MockOpenLocationSettings openSettings;

  setUpAll(() {
    registerFallbackValue(none);
    registerFallbackValue(LocationAccess.denied);
  });

  setUp(() {
    watch = MockWatchActiveTrip();
    start = MockStartTrip();
    end = MockEndTrip();
    resume = MockResumeTrip();
    discard = MockDiscardTrip();
    stop = MockStopTripRecording();
    getAccess = MockGetLocationAccess();
    requestAccess = MockRequestLocationAccess();
    openSettings = MockOpenLocationSettings();
    when(() => start(any())).thenAnswer((_) async => ok);
    when(() => stop(any())).thenAnswer((_) async => ok);
  });

  TripRecordingBloc build() => TripRecordingBloc(
    watchActiveTrip: watch,
    startTrip: start,
    endTrip: end,
    resumeTrip: resume,
    discardTrip: discard,
    stopTripRecording: stop,
    getLocationAccess: getAccess,
    requestLocationAccess: requestAccess,
    openLocationSettings: openSettings,
  );

  void access(LocationAccess value) =>
      when(() => getAccess(any())).thenAnswer((_) async => Success(value));

  final trip = activeTrip();
  final running = TripInProgress(trip);
  const busy = true;

  blocTest<TripRecordingBloc, TripRecordingState>(
    'follows the readings, and goes idle when the trip is gone',
    setUp: () => when(() => watch(any())).thenAnswer(
      (_) => Stream.fromIterable([
        const Success<ActiveTrip?>(null),
        Success<ActiveTrip?>(trip),
        const Err<ActiveTrip?>(CacheFailure()),
        const Success<ActiveTrip?>(null),
      ]),
    ),
    build: build,
    act: (bloc) => bloc.add(const TripRecordingStarted()),
    expect: () => [const TripIdle(), running, const TripIdle()],
  );

  blocTest<TripRecordingBloc, TripRecordingState>(
    'signing out stops recording',
    build: build,
    seed: () => running,
    act: (bloc) => bloc.add(const TripRecordingStopped()),
    expect: () => [const TripRecordingInitial()],
    verify: (_) => verify(() => stop(none)).called(1),
  );

  group('starting', () {
    blocTest<TripRecordingBloc, TripRecordingState>(
      'starts at once when access is granted',
      setUp: () => access(LocationAccess.granted),
      build: build,
      act: (bloc) => bloc.add(const TripStartRequested()),
      expect: () => [const TripStartInProgress()],
      verify: (_) => verify(() => start(none)).called(1),
    );

    blocTest<TripRecordingBloc, TripRecordingState>(
      'explains before asking',
      setUp: () => access(LocationAccess.denied),
      build: build,
      act: (bloc) => bloc.add(const TripStartRequested()),
      expect: () => [
        const TripStartInProgress(),
        const TripPermissionExplanation(),
      ],
      verify: (_) => verifyNever(() => requestAccess(any())),
    );

    blocTest<TripRecordingBloc, TripRecordingState>(
      'shows why when refused',
      setUp: () =>
          when(() => requestAccess(any()))
              .thenAnswer((_) async => const Success(LocationAccess.denied)),
      build: build,
      act: (bloc) => bloc.add(const TripPermissionRequested()),
      expect: () => [
        const TripStartInProgress(),
        const TripPermissionBlocked(LocationAccess.denied),
      ],
      verify: (_) => verifyNever(() => start(any())),
    );

    blocTest<TripRecordingBloc, TripRecordingState>(
      'reports blocked access and failures',
      setUp: () {
        access(LocationAccess.serviceOff);
        when(() => requestAccess(any()))
            .thenAnswer((_) async => const Err(PermissionFailure()));
      },
      build: build,
      act: (bloc) async {
        bloc.add(const TripStartRequested());
        await pumpEventQueue();
        bloc.add(const TripPermissionRequested());
      },
      expect: () => [
        const TripStartInProgress(),
        const TripPermissionBlocked(LocationAccess.serviceOff),
        const TripStartInProgress(),
        const TripStartFailure(PermissionFailure()),
      ],
    );

    blocTest<TripRecordingBloc, TripRecordingState>(
      'a failed start is reported',
      setUp: () {
        access(LocationAccess.granted);
        when(() => start(any()))
            .thenAnswer((_) async => const Err(CacheFailure()));
      },
      build: build,
      act: (bloc) => bloc.add(const TripStartRequested()),
      expect: () => [
        const TripStartInProgress(),
        const TripStartFailure(CacheFailure()),
      ],
    );

    blocTest<TripRecordingBloc, TripRecordingState>(
      'does nothing while a trip is unfinished',
      build: build,
      seed: () => running,
      act: (bloc) => bloc.add(const TripStartRequested()),
      expect: () => <TripRecordingState>[],
    );

    blocTest<TripRecordingBloc, TripRecordingState>(
      'opens the settings and leaves once access is granted',
      setUp: () {
        when(() => openSettings(any())).thenAnswer((_) async => ok);
        access(LocationAccess.granted);
      },
      build: build,
      seed: () => const TripPermissionBlocked(LocationAccess.deniedForever),
      act: (bloc) async {
        bloc.add(const TripPermissionSettingsOpened());
        await pumpEventQueue();
        bloc.add(const TripPermissionRechecked());
      },
      expect: () => [const TripIdle()],
      verify: (_) =>
          verify(() => openSettings(LocationAccess.deniedForever)).called(1),
    );
  });

  group('actions on the trip', () {
    blocTest<TripRecordingBloc, TripRecordingState>(
      'ends and saves',
      setUp: () =>
          when(() => end(any()))
              .thenAnswer((_) async => Success<Trip>(sampleTrip)),
      build: build,
      seed: () => running,
      act: (bloc) => bloc.add(const TripEndRequested()),
      expect: () => [
        TripInProgress(trip, isBusy: busy),
        TripSaveSuccess(sampleTrip),
      ],
    );

    blocTest<TripRecordingBloc, TripRecordingState>(
      'keeps the trip when ending, resuming or discarding fails',
      setUp: () {
        when(() => end(any()))
            .thenAnswer((_) async => const Err(NetworkFailure()));
        when(() => resume(any()))
            .thenAnswer((_) async => const Err(CacheFailure()));
        when(() => discard(any()))
            .thenAnswer((_) async => const Err(CacheFailure()));
      },
      build: build,
      seed: () => running,
      act: (bloc) async {
        for (final event in const <TripRecordingActionEvent>[
          TripEndRequested(),
          TripResumeRequested(),
          TripDiscardRequested(),
        ]) {
          bloc.add(event);
          await pumpEventQueue();
        }
      },
      expect: () => [
        TripInProgress(trip, isBusy: busy),
        TripInProgress(trip, failure: const NetworkFailure()),
        TripInProgress(trip, isBusy: busy),
        TripInProgress(trip, failure: const CacheFailure()),
        TripInProgress(trip, isBusy: busy),
        TripInProgress(trip, failure: const CacheFailure()),
      ],
    );

    blocTest<TripRecordingBloc, TripRecordingState>(
      'resumes and discards',
      setUp: () {
        when(() => resume(any())).thenAnswer((_) async => ok);
        when(() => discard(any())).thenAnswer((_) async => ok);
      },
      build: build,
      seed: () => running,
      act: (bloc) async {
        bloc.add(const TripResumeRequested());
        await pumpEventQueue();
        bloc.add(const TripDiscardRequested());
      },
      expect: () => [
        TripInProgress(trip, isBusy: busy),
        running,
        TripInProgress(trip, isBusy: busy),
        const TripDiscardSuccess(),
      ],
    );

    late StreamController<Result<ActiveTrip?>> readings;
    late Completer<Result<Trip>> saving;

    blocTest<TripRecordingBloc, TripRecordingState>(
      'ignores readings while saving',
      setUp: () {
        readings = StreamController();
        saving = Completer();
        when(() => watch(any())).thenAnswer((_) => readings.stream);
        when(() => end(any())).thenAnswer((_) => saving.future);
      },
      build: build,
      act: (bloc) async {
        bloc.add(const TripRecordingStarted());
        readings.add(Success(trip));
        await pumpEventQueue();
        bloc.add(const TripEndRequested());
        await pumpEventQueue();
        readings.add(const Success(null));
        await pumpEventQueue();
        saving.complete(Success(sampleTrip));
        await pumpEventQueue();
        readings.add(const Success(null));
      },
      expect: () => [
        running,
        TripInProgress(trip, isBusy: busy),
        TripSaveSuccess(sampleTrip),
      ],
      tearDown: () => readings.close(),
    );
  });
}
