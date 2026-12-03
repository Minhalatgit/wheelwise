import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/profile/domain/entities/profile.dart';
import 'package:wheelwise/features/profile/domain/usecases/get_profile.dart';

import '../../../../helpers/mocks/profile_mocks.dart';

void main() {
  late MockProfileRepository repository;
  late GetProfile getProfile;

  const profile = Profile(id: 'u1', email: 'ali@example.com', fullName: 'Ali');

  setUp(() {
    repository = MockProfileRepository();
    getProfile = GetProfile(repository);
  });

  test('returns the profile from the repository', () async {
    when(() => repository.getProfile())
        .thenAnswer((_) async => const Success(profile));

    expect(await getProfile(const NoParams()), const Success(profile));
  });

  test('returns the repository failure', () async {
    when(() => repository.getProfile())
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(
      await getProfile(const NoParams()),
      const Err<Profile>(NetworkFailure()),
    );
  });
}
