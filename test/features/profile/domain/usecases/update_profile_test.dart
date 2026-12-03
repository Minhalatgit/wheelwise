import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/domain/entities/picked_image.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/profile/domain/entities/profile.dart';
import 'package:wheelwise/features/profile/domain/usecases/update_profile.dart';

import '../../../../helpers/mocks/profile_mocks.dart';

void main() {
  late MockProfileRepository repository;
  late UpdateProfile updateProfile;

  const profile = Profile(id: 'u1', email: 'ali@example.com', fullName: 'Ali');
  final image = PickedImage(
    bytes: Uint8List.fromList([1, 2, 3]),
    fileName: 'me.jpg',
    mimeType: 'image/jpeg',
  );
  const invalid = Err<Profile>(
    ValidationFailure(ValidationReason.invalidInput),
  );

  setUp(() {
    repository = MockProfileRepository();
    updateProfile = UpdateProfile(repository);
    when(
      () => repository.updateProfile(
        fullName: any(named: 'fullName'),
        phone: any(named: 'phone'),
        city: any(named: 'city'),
        newAvatar: any(named: 'newAvatar'),
        removeAvatar: any(named: 'removeAvatar'),
      ),
    ).thenAnswer((_) async => const Success(profile));
  });

  void verifyNoSave() => verifyNever(
    () => repository.updateProfile(
      fullName: any(named: 'fullName'),
      phone: any(named: 'phone'),
      city: any(named: 'city'),
      newAvatar: any(named: 'newAvatar'),
      removeAvatar: any(named: 'removeAvatar'),
    ),
  );

  test('trims values and saves them', () async {
    final result = await updateProfile(
      const UpdateProfileParams(
        fullName: '  Ali Khan ',
        phone: ' 0300 1234567 ',
        city: ' Karachi ',
      ),
    );

    expect(result, const Success(profile));
    verify(
      () => repository.updateProfile(
        fullName: 'Ali Khan',
        phone: '0300 1234567',
        city: 'Karachi',
        newAvatar: null,
        removeAvatar: false,
      ),
    ).called(1);
  });

  test('saves a blank phone and city as none', () async {
    await updateProfile(
      const UpdateProfileParams(fullName: 'Ali', phone: '  ', city: ''),
    );

    verify(
      () => repository.updateProfile(
        fullName: 'Ali',
        phone: null,
        city: null,
        newAvatar: null,
        removeAvatar: false,
      ),
    ).called(1);
  });

  test('passes a new photo', () async {
    await updateProfile(UpdateProfileParams(fullName: 'Ali', newAvatar: image));

    verify(
      () => repository.updateProfile(
        fullName: 'Ali',
        phone: null,
        city: null,
        newAvatar: image,
        removeAvatar: false,
      ),
    ).called(1);
  });

  test('passes a photo removal', () async {
    await updateProfile(
      const UpdateProfileParams(fullName: 'Ali', removeAvatar: true),
    );

    verify(
      () => repository.updateProfile(
        fullName: 'Ali',
        phone: null,
        city: null,
        newAvatar: null,
        removeAvatar: true,
      ),
    ).called(1);
  });

  test('a new photo wins over a removal', () async {
    await updateProfile(
      UpdateProfileParams(
        fullName: 'Ali',
        newAvatar: image,
        removeAvatar: true,
      ),
    );

    verify(
      () => repository.updateProfile(
        fullName: 'Ali',
        phone: null,
        city: null,
        newAvatar: image,
        removeAvatar: false,
      ),
    ).called(1);
  });

  test('returns the repository failure', () async {
    when(
      () => repository.updateProfile(
        fullName: any(named: 'fullName'),
        phone: any(named: 'phone'),
        city: any(named: 'city'),
        newAvatar: any(named: 'newAvatar'),
        removeAvatar: any(named: 'removeAvatar'),
      ),
    ).thenAnswer((_) async => const Err(ServerFailure()));

    expect(
      await updateProfile(const UpdateProfileParams(fullName: 'Ali')),
      const Err<Profile>(ServerFailure()),
    );
  });

  test('accepts values at the database limits (in code points)', () async {
    final result = await updateProfile(
      UpdateProfileParams(
        fullName: '🚗' * Profile.maxFullNameLength,
        phone: '1' * Profile.maxPhoneLength,
        city: 'é' * Profile.maxCityLength,
      ),
    );

    expect(result, const Success(profile));
  });

  for (final (name, params) in [
    ('an empty name', const UpdateProfileParams(fullName: '   ')),
    (
      'a name over the limit',
      UpdateProfileParams(fullName: 'a' * (Profile.maxFullNameLength + 1)),
    ),
    (
      'a name over the limit in code points',
      UpdateProfileParams(fullName: '🚗' * (Profile.maxFullNameLength + 1)),
    ),
    (
      'a phone over the limit',
      UpdateProfileParams(
        fullName: 'Ali',
        phone: '1' * (Profile.maxPhoneLength + 1),
      ),
    ),
    (
      'a city over the limit',
      UpdateProfileParams(
        fullName: 'Ali',
        city: 'a' * (Profile.maxCityLength + 1),
      ),
    ),
  ]) {
    test('rejects $name without saving', () async {
      expect(await updateProfile(params), invalid);
      verifyNoSave();
    });
  }
}
