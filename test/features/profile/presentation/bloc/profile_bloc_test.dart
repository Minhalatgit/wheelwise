import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/profile/domain/entities/profile.dart';
import 'package:wheelwise/features/profile/presentation/bloc/profile_bloc.dart';

import '../../../../helpers/mocks/profile_mocks.dart';

void main() {
  late MockGetProfile getProfile;

  const profile = Profile(id: 'u1', email: 'ali@example.com', fullName: 'Ali');
  const renamed = Profile(
    id: 'u1',
    email: 'ali@example.com',
    fullName: 'Ali Khan',
  );

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() => getProfile = MockGetProfile());

  ProfileBloc buildBloc() => ProfileBloc(getProfile: getProfile);

  test('initial state is ProfileInitial', () {
    expect(buildBloc().state, const ProfileInitial());
  });

  group('ProfileRequested', () {
    blocTest<ProfileBloc, ProfileState>(
      'loads the profile',
      setUp: () =>
          when(() => getProfile(any()))
              .thenAnswer((_) async => const Success(profile)),
      build: buildBloc,
      act: (bloc) => bloc.add(const ProfileRequested()),
      expect: () => const [
        ProfileLoadInProgress(),
        ProfileLoadSuccess(profile),
      ],
      verify: (_) => verify(() => getProfile(const NoParams())).called(1),
    );

    blocTest<ProfileBloc, ProfileState>(
      'emits the failure',
      setUp: () =>
          when(() => getProfile(any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: buildBloc,
      act: (bloc) => bloc.add(const ProfileRequested()),
      expect: () => const [
        ProfileLoadInProgress(),
        ProfileLoadFailure(NetworkFailure()),
      ],
    );
  });

  group('ProfileRefreshed', () {
    blocTest<ProfileBloc, ProfileState>(
      'replaces the shown profile without a loading state',
      setUp: () =>
          when(() => getProfile(any()))
              .thenAnswer((_) async => const Success(renamed)),
      build: buildBloc,
      seed: () => const ProfileLoadSuccess(profile),
      act: (bloc) => bloc.add(const ProfileRefreshed()),
      expect: () => const [ProfileLoadSuccess(renamed)],
    );

    blocTest<ProfileBloc, ProfileState>(
      'keeps the shown profile when reloading fails',
      setUp: () =>
          when(() => getProfile(any()))
              .thenAnswer((_) async => const Err(ServerFailure())),
      build: buildBloc,
      seed: () => const ProfileLoadSuccess(profile),
      act: (bloc) => bloc.add(const ProfileRefreshed()),
      expect: () => const [
        ProfileRefreshFailure(profile: profile, failure: ServerFailure()),
      ],
    );

    blocTest<ProfileBloc, ProfileState>(
      'after a failed refresh, a successful one shows the new profile',
      setUp: () =>
          when(() => getProfile(any()))
              .thenAnswer((_) async => const Success(renamed)),
      build: buildBloc,
      seed: () => const ProfileRefreshFailure(
        profile: profile,
        failure: ServerFailure(),
      ),
      act: (bloc) => bloc.add(const ProfileRefreshed()),
      expect: () => const [ProfileLoadSuccess(renamed)],
    );

    blocTest<ProfileBloc, ProfileState>(
      'without a profile yet, loads normally',
      setUp: () =>
          when(() => getProfile(any()))
              .thenAnswer((_) async => const Success(profile)),
      build: buildBloc,
      seed: () => const ProfileLoadFailure(NetworkFailure()),
      act: (bloc) => bloc.add(const ProfileRefreshed()),
      expect: () => const [
        ProfileLoadInProgress(),
        ProfileLoadSuccess(profile),
      ],
    );
  });
}
