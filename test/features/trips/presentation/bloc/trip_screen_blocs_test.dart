import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/trips/domain/entities/location_access.dart';
import 'package:wheelwise/features/trips/domain/entities/trip.dart';
import 'package:wheelwise/features/trips/domain/entities/trip_history.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_detail_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_history_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_settings_bloc.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/get_vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/set_default_vehicle.dart';

import '../../../../helpers/mocks/trips_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../trip_test_data.dart';

void main() {
  const ok = Success<void>(null);

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const GetVehicleParams('x'));
    registerFallbackValue(const SetDefaultVehicleParams('x'));
    registerFallbackValue(LocationAccess.denied);
  });

  group('TripHistoryBloc', () {
    late MockWatchDefaultVehicle watch;
    late MockGetTripHistory getHistory;

    setUp(() {
      watch = MockWatchDefaultVehicle();
      getHistory = MockGetTripHistory();
      when(() => watch(any()))
          .thenAnswer((_) => Stream.value(Success(corolla)));
      when(() => getHistory(corolla.id))
          .thenAnswer((_) async => Success(sampleHistory));
    });

    TripHistoryBloc build() =>
        TripHistoryBloc(watchDefaultVehicle: watch, getTripHistory: getHistory);

    final loaded = TripHistoryLoadSuccess(corolla, sampleHistory);

    blocTest<TripHistoryBloc, TripHistoryState>(
      'loads the default vehicle\'s trips',
      build: build,
      act: (bloc) => bloc.add(const TripHistoryRequested()),
      expect: () => [const TripHistoryLoadInProgress(), loaded],
    );

    blocTest<TripHistoryBloc, TripHistoryState>(
      'has nothing without a vehicle',
      setUp: () =>
          when(() => watch(any()))
              .thenAnswer((_) => Stream.value(const Success<Vehicle?>(null))),
      build: build,
      act: (bloc) => bloc.add(const TripHistoryRequested()),
      expect: () => [
        const TripHistoryLoadInProgress(),
        const TripHistoryNoVehicle(),
      ],
    );

    blocTest<TripHistoryBloc, TripHistoryState>(
      'reports a failed load',
      setUp: () => when(() => getHistory(corolla.id))
          .thenAnswer((_) async => const Err<TripHistory>(NetworkFailure())),
      build: build,
      act: (bloc) => bloc.add(const TripHistoryRequested()),
      expect: () => [
        const TripHistoryLoadInProgress(),
        const TripHistoryLoadFailure(NetworkFailure()),
      ],
    );

    blocTest<TripHistoryBloc, TripHistoryState>(
      'a failed refresh keeps the list',
      setUp: () => when(
        () => watch(any()),
      ).thenAnswer((_) => Stream.value(const Err<Vehicle?>(NetworkFailure()))),
      build: build,
      seed: () => loaded,
      act: (bloc) => bloc.add(const TripHistoryRefreshed()),
      expect: () => [
        TripHistoryRefreshFailure(
          corolla,
          sampleHistory,
          const NetworkFailure(),
        ),
      ],
    );
  });

  group('TripDetailBloc', () {
    late MockGetTrip getTrip;
    late MockGetVehicle getVehicle;
    late MockDeleteTrip deleteTrip;

    setUp(() {
      getTrip = MockGetTrip();
      getVehicle = MockGetVehicle();
      deleteTrip = MockDeleteTrip();
      when(() => getTrip('t1'))
          .thenAnswer((_) async => Success<Trip>(sampleTrip));
      when(() => getVehicle(any())).thenAnswer((_) async => Success(corolla));
    });

    TripDetailBloc build() => TripDetailBloc(
      getTrip: getTrip,
      getVehicle: getVehicle,
      deleteTrip: deleteTrip,
    );

    blocTest<TripDetailBloc, TripDetailState>(
      'loads the trip and its vehicle',
      build: build,
      act: (bloc) => bloc.add(const TripDetailRequested('t1')),
      expect: () => [
        const TripDetailLoadInProgress(),
        TripDetailLoadSuccess(sampleTrip, corolla),
      ],
    );

    blocTest<TripDetailBloc, TripDetailState>(
      'shows the trip without a vehicle that cannot be read',
      setUp: () =>
          when(() => getVehicle(any()))
              .thenAnswer((_) async => const Err(NotFoundFailure())),
      build: build,
      act: (bloc) => bloc.add(const TripDetailRequested('t1')),
      expect: () => [
        const TripDetailLoadInProgress(),
        TripDetailLoadSuccess(sampleTrip, null),
      ],
    );

    blocTest<TripDetailBloc, TripDetailState>(
      'reports a failed load',
      setUp: () =>
          when(() => getTrip('t1'))
              .thenAnswer((_) async => const Err(NotFoundFailure())),
      build: build,
      act: (bloc) => bloc.add(const TripDetailRequested('t1')),
      expect: () => [
        const TripDetailLoadInProgress(),
        const TripDetailLoadFailure('t1', NotFoundFailure()),
      ],
    );

    blocTest<TripDetailBloc, TripDetailState>(
      'deletes',
      setUp: () => when(() => deleteTrip('t1')).thenAnswer((_) async => ok),
      build: build,
      seed: () => TripDetailLoadSuccess(sampleTrip, corolla),
      act: (bloc) => bloc.add(const TripDetailDeleted()),
      expect: () => [
        TripDetailDeleteInProgress(sampleTrip, corolla),
        TripDetailDeleteSuccess(sampleTrip, corolla),
      ],
    );

    blocTest<TripDetailBloc, TripDetailState>(
      'reports a failed delete',
      setUp: () =>
          when(() => deleteTrip('t1'))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: build,
      seed: () => TripDetailLoadSuccess(sampleTrip, corolla),
      act: (bloc) => bloc.add(const TripDetailDeleted()),
      expect: () => [
        TripDetailDeleteInProgress(sampleTrip, corolla),
        TripDetailDeleteFailure(sampleTrip, corolla, const NetworkFailure()),
      ],
    );
  });

  group('TripSettingsBloc', () {
    late MockWatchVehicles watch;
    late MockSetDefaultVehicle setDefault;
    late MockGetLocationAccess getAccess;
    late MockRequestLocationAccess requestAccess;
    late MockOpenLocationSettings openSettings;

    setUp(() {
      watch = MockWatchVehicles();
      setDefault = MockSetDefaultVehicle();
      getAccess = MockGetLocationAccess();
      requestAccess = MockRequestLocationAccess();
      openSettings = MockOpenLocationSettings();
      when(() => watch(any()))
          .thenAnswer((_) => Stream.value(Success([corolla])));
      when(() => getAccess(any()))
          .thenAnswer((_) async => const Success(LocationAccess.denied));
      when(() => requestAccess(any()))
          .thenAnswer((_) async => const Success(LocationAccess.granted));
    });

    TripSettingsBloc build() => TripSettingsBloc(
      watchVehicles: watch,
      setDefaultVehicle: setDefault,
      getLocationAccess: getAccess,
      requestLocationAccess: requestAccess,
      openLocationSettings: openSettings,
    );

    final denied = TripSettingsLoadSuccess([corolla], LocationAccess.denied);
    final granted = TripSettingsLoadSuccess([corolla], LocationAccess.granted);

    blocTest<TripSettingsBloc, TripSettingsState>(
      'loads, then asks for access',
      build: build,
      act: (bloc) async {
        bloc.add(const TripSettingsRequested());
        await pumpEventQueue();
        bloc.add(const TripSettingsLocationActionRequested());
      },
      expect: () => [const TripSettingsLoadInProgress(), denied, granted],
    );

    blocTest<TripSettingsBloc, TripSettingsState>(
      'opens the settings when asking is no longer possible',
      setUp: () {
        when(
          () => getAccess(any()),
        ).thenAnswer((_) async => const Success(LocationAccess.deniedForever));
        when(() => openSettings(any()))
            .thenAnswer((_) async => const Err(PermissionFailure()));
      },
      build: build,
      act: (bloc) async {
        bloc.add(const TripSettingsRequested());
        await pumpEventQueue();
        bloc.add(const TripSettingsLocationActionRequested());
      },
      skip: 2,
      expect: () => [
        TripSettingsActionFailure(
          [corolla],
          LocationAccess.deniedForever,
          const PermissionFailure(),
        ),
      ],
    );

    blocTest<TripSettingsBloc, TripSettingsState>(
      'reads access again, and selects a default vehicle',
      setUp: () =>
          when(() => setDefault(any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: build,
      seed: () => granted,
      act: (bloc) async {
        bloc.add(const TripSettingsAccessRefreshed());
        await pumpEventQueue();
        bloc.add(const TripSettingsDefaultVehicleSelected('v2'));
      },
      expect: () => [
        denied,
        TripSettingsActionFailure(
          [corolla],
          LocationAccess.denied,
          const NetworkFailure(),
        ),
      ],
      verify: (_) =>
          verify(() => setDefault(const SetDefaultVehicleParams('v2')))
              .called(1),
    );

    blocTest<TripSettingsBloc, TripSettingsState>(
      'reports a failed load',
      setUp: () => when(() => watch(any())).thenAnswer(
        (_) => Stream.value(const Err<List<Vehicle>>(NetworkFailure())),
      ),
      build: build,
      act: (bloc) => bloc.add(const TripSettingsRequested()),
      expect: () => [
        const TripSettingsLoadInProgress(),
        const TripSettingsLoadFailure(NetworkFailure()),
      ],
    );
  });
}
