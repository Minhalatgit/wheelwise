import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/home/domain/usecases/get_home_dashboard.dart';
import 'package:wheelwise/features/home/presentation/bloc/home_bloc.dart';
import 'package:wheelwise/features/profile/domain/entities/profile.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';

import '../../../../helpers/mocks/home_mocks.dart';
import '../../../../helpers/mocks/profile_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../home_test_data.dart';

void main() {
  late MockWatchDefaultVehicle watch;
  late MockGetHomeDashboard getDashboard;
  late MockGetProfile getProfile;

  final today = DateTime(2026, 12, 3);
  const failure = NetworkFailure();
  final loaded = HomeLoadSuccess(
    firstName: 'Ali',
    vehicle: corolla,
    dashboard: sampleDashboard,
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(
      GetHomeDashboardParams(vehicle: corolla, today: DateTime(2026)),
    );
  });

  setUp(() {
    watch = MockWatchDefaultVehicle();
    getDashboard = MockGetHomeDashboard();
    getProfile = MockGetProfile();
    when(() => getProfile(any())).thenAnswer(
      (_) async => const Success(
        Profile(id: 'u1', email: 'a@b.com', fullName: ' Ali Khan '),
      ),
    );
    when(() => getDashboard(any()))
        .thenAnswer((_) async => Success(sampleDashboard));
  });

  void vehicle(Result<Vehicle?> result) =>
      when(() => watch(any())).thenAnswer((_) => Stream.value(result));

  HomeBloc build() => HomeBloc(
    watchDefaultVehicle: watch,
    getHomeDashboard: getDashboard,
    getProfile: getProfile,
    clock: () => today,
  );

  blocTest<HomeBloc, HomeState>(
    'loads the dashboard of the default vehicle',
    setUp: () => vehicle(Success(corolla)),
    build: build,
    act: (bloc) => bloc.add(const HomeRequested()),
    expect: () => [const HomeLoadInProgress(), loaded],
    verify: (_) => verify(
      () =>
          getDashboard(GetHomeDashboardParams(vehicle: corolla, today: today)),
    ).called(1),
  );

  blocTest<HomeBloc, HomeState>(
    'greets without a name when the profile fails',
    setUp: () {
      when(() => getProfile(any())).thenAnswer((_) async => const Err(failure));
      vehicle(const Success(null));
    },
    build: build,
    act: (bloc) => bloc.add(const HomeRequested()),
    expect: () => [const HomeLoadInProgress(), const HomeNoVehicle()],
  );

  blocTest<HomeBloc, HomeState>(
    'reports a failed vehicle load',
    setUp: () => vehicle(const Err(failure)),
    build: build,
    act: (bloc) => bloc.add(const HomeRequested()),
    expect: () => [
      const HomeLoadInProgress(),
      const HomeLoadFailure(failure, firstName: 'Ali'),
    ],
  );

  blocTest<HomeBloc, HomeState>(
    'reports a failed dashboard load',
    setUp: () {
      vehicle(Success(corolla));
      when(() => getDashboard(any()))
          .thenAnswer((_) async => const Err(failure));
    },
    build: build,
    act: (bloc) => bloc.add(const HomeRequested()),
    expect: () => [
      const HomeLoadInProgress(),
      const HomeLoadFailure(failure, firstName: 'Ali'),
    ],
  );

  blocTest<HomeBloc, HomeState>(
    'a failed refresh keeps the content',
    setUp: () {
      vehicle(Success(corolla));
      when(() => getDashboard(any()))
          .thenAnswer((_) async => const Err(failure));
    },
    build: build,
    seed: () => loaded,
    act: (bloc) => bloc.add(const HomeRefreshed()),
    expect: () => [
      HomeRefreshFailure(
        firstName: 'Ali',
        vehicle: corolla,
        dashboard: sampleDashboard,
        failure: failure,
      ),
    ],
  );

  blocTest<HomeBloc, HomeState>(
    "never keeps another vehicle's figures",
    setUp: () {
      vehicle(Success(honda));
      when(() => getDashboard(any()))
          .thenAnswer((_) async => const Err(failure));
    },
    build: build,
    seed: () => loaded,
    act: (bloc) => bloc.add(const HomeRefreshed()),
    expect: () => [const HomeLoadFailure(failure, firstName: 'Ali')],
  );
}
