import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/domain/entities/image_source_type.dart';
import 'package:wheelwise/core/media/domain/entities/picked_image.dart';
import 'package:wheelwise/core/media/domain/usecases/pick_image.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/profile/domain/entities/profile.dart';
import 'package:wheelwise/features/profile/domain/usecases/update_profile.dart';
import 'package:wheelwise/features/profile/presentation/bloc/edit_profile_bloc.dart';

import '../../../../helpers/mocks.dart';
import '../../../../helpers/mocks/profile_mocks.dart';

void main() {
  late MockGetProfile getProfile;
  late MockUpdateProfile updateProfile;
  late MockPickImage pickImage;

  const profile = Profile(
    id: 'u1',
    email: 'ali@example.com',
    fullName: 'Ali',
    avatarPath: 'u1/avatar.jpg',
    avatarUrl: 'https://signed',
  );
  const noPhoto = Profile(id: 'u1', email: 'ali@example.com', fullName: 'Ali');
  const saved = Profile(
    id: 'u1',
    email: 'ali@example.com',
    fullName: 'Ali Khan',
    city: 'Lahore',
  );
  final image = PickedImage(
    bytes: Uint8List.fromList([1, 2, 3]),
    fileName: 'me.jpg',
    mimeType: 'image/jpeg',
  );
  const submitted = EditProfileSubmitted(
    fullName: 'Ali Khan',
    phone: '',
    city: 'Lahore',
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const PickImageParams(ImageSourceType.gallery));
    registerFallbackValue(const UpdateProfileParams(fullName: ''));
  });

  setUp(() {
    getProfile = MockGetProfile();
    updateProfile = MockUpdateProfile();
    pickImage = MockPickImage();
  });

  EditProfileBloc buildBloc() => EditProfileBloc(
    getProfile: getProfile,
    updateProfile: updateProfile,
    pickImage: pickImage,
  );

  test('initial state is EditProfileInitial', () {
    expect(buildBloc().state, const EditProfileInitial());
  });

  group('EditProfileStarted', () {
    blocTest<EditProfileBloc, EditProfileState>(
      'loads the profile into the form',
      setUp: () =>
          when(() => getProfile(any()))
              .thenAnswer((_) async => const Success(profile)),
      build: buildBloc,
      act: (bloc) => bloc.add(const EditProfileStarted()),
      expect: () => const [
        EditProfileLoadInProgress(),
        EditProfileReady(profile: profile),
      ],
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'emits the load failure',
      setUp: () =>
          when(() => getProfile(any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: buildBloc,
      act: (bloc) => bloc.add(const EditProfileStarted()),
      expect: () => const [
        EditProfileLoadInProgress(),
        EditProfileLoadFailure(NetworkFailure()),
      ],
    );
  });

  group('EditProfilePhotoPicked', () {
    blocTest<EditProfileBloc, EditProfileState>(
      'holds the picked photo without uploading it',
      setUp: () =>
          when(() => pickImage(any())).thenAnswer((_) async => Success(image)),
      build: buildBloc,
      seed: () => const EditProfileReady(profile: profile),
      act: (bloc) =>
          bloc.add(const EditProfilePhotoPicked(ImageSourceType.camera)),
      expect: () => [EditProfileReady(profile: profile, newAvatar: image)],
      verify: (_) {
        verify(() => pickImage(const PickImageParams(ImageSourceType.camera)))
            .called(1);
        verifyNever(() => updateProfile(any()));
      },
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'replaces a pending removal',
      setUp: () =>
          when(() => pickImage(any())).thenAnswer((_) async => Success(image)),
      build: buildBloc,
      seed: () => const EditProfileReady(profile: profile, avatarRemoved: true),
      act: (bloc) =>
          bloc.add(const EditProfilePhotoPicked(ImageSourceType.gallery)),
      expect: () => [EditProfileReady(profile: profile, newAvatar: image)],
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'does nothing when the user cancels',
      setUp: () =>
          when(() => pickImage(any()))
              .thenAnswer((_) async => const Success<PickedImage?>(null)),
      build: buildBloc,
      seed: () => const EditProfileReady(profile: profile),
      act: (bloc) =>
          bloc.add(const EditProfilePhotoPicked(ImageSourceType.gallery)),
      expect: () => const <EditProfileState>[],
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'reports a failed pick and keeps the current choice',
      setUp: () =>
          when(() => pickImage(any()))
              .thenAnswer((_) async => const Err(PermissionFailure())),
      build: buildBloc,
      seed: () => EditProfileReady(profile: profile, newAvatar: image),
      act: (bloc) =>
          bloc.add(const EditProfilePhotoPicked(ImageSourceType.camera)),
      expect: () => [
        EditProfilePhotoFailure(
          profile: profile,
          newAvatar: image,
          failure: const PermissionFailure(),
        ),
      ],
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'is ignored before the profile is loaded',
      build: buildBloc,
      act: (bloc) =>
          bloc.add(const EditProfilePhotoPicked(ImageSourceType.camera)),
      expect: () => const <EditProfileState>[],
      verify: (_) => verifyNever(() => pickImage(any())),
    );
  });

  group('EditProfilePhotoRemoved', () {
    blocTest<EditProfileBloc, EditProfileState>(
      'marks a saved photo for removal',
      build: buildBloc,
      seed: () => const EditProfileReady(profile: profile),
      act: (bloc) => bloc.add(const EditProfilePhotoRemoved()),
      expect: () => const [
        EditProfileReady(profile: profile, avatarRemoved: true),
      ],
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'drops a photo picked in this session',
      build: buildBloc,
      seed: () => EditProfileReady(profile: noPhoto, newAvatar: image),
      act: (bloc) => bloc.add(const EditProfilePhotoRemoved()),
      expect: () => const [EditProfileReady(profile: noPhoto)],
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'is ignored before the profile is loaded',
      build: buildBloc,
      act: (bloc) => bloc.add(const EditProfilePhotoRemoved()),
      expect: () => const <EditProfileState>[],
    );
  });

  group('EditProfileSubmitted', () {
    blocTest<EditProfileBloc, EditProfileState>(
      'saves the values with the picked photo',
      setUp: () =>
          when(() => updateProfile(any()))
              .thenAnswer((_) async => const Success(saved)),
      build: buildBloc,
      seed: () => EditProfileReady(profile: profile, newAvatar: image),
      act: (bloc) => bloc.add(submitted),
      expect: () => [
        EditProfileSubmitInProgress(profile: profile, newAvatar: image),
        const EditProfileSubmitSuccess(profile: saved),
      ],
      verify: (_) => verify(
        () => updateProfile(
          UpdateProfileParams(
            fullName: 'Ali Khan',
            phone: '',
            city: 'Lahore',
            newAvatar: image,
          ),
        ),
      ).called(1),
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'passes a pending photo removal',
      setUp: () =>
          when(() => updateProfile(any()))
              .thenAnswer((_) async => const Success(saved)),
      build: buildBloc,
      seed: () => const EditProfileReady(profile: profile, avatarRemoved: true),
      act: (bloc) => bloc.add(submitted),
      expect: () => const [
        EditProfileSubmitInProgress(profile: profile, avatarRemoved: true),
        EditProfileSubmitSuccess(profile: saved),
      ],
      verify: (_) => verify(
        () => updateProfile(
          const UpdateProfileParams(
            fullName: 'Ali Khan',
            phone: '',
            city: 'Lahore',
            removeAvatar: true,
          ),
        ),
      ).called(1),
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'keeps the photo choice when saving fails',
      setUp: () =>
          when(() => updateProfile(any()))
              .thenAnswer((_) async => const Err(ServerFailure())),
      build: buildBloc,
      seed: () => EditProfileReady(profile: profile, newAvatar: image),
      act: (bloc) => bloc.add(submitted),
      expect: () => [
        EditProfileSubmitInProgress(profile: profile, newAvatar: image),
        EditProfileSubmitFailure(
          profile: profile,
          newAvatar: image,
          failure: const ServerFailure(),
        ),
      ],
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'can retry after a failure',
      setUp: () =>
          when(() => updateProfile(any()))
              .thenAnswer((_) async => const Success(saved)),
      build: buildBloc,
      seed: () => const EditProfileSubmitFailure(
        profile: profile,
        failure: ServerFailure(),
      ),
      act: (bloc) => bloc.add(submitted),
      expect: () => const [
        EditProfileSubmitInProgress(profile: profile),
        EditProfileSubmitSuccess(profile: saved),
      ],
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'ignores double taps',
      setUp: () => when(() => updateProfile(any())).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return const Success(saved);
      }),
      build: buildBloc,
      seed: () => const EditProfileReady(profile: profile),
      act: (bloc) => bloc
        ..add(submitted)
        ..add(submitted),
      wait: const Duration(milliseconds: 50),
      expect: () => const [
        EditProfileSubmitInProgress(profile: profile),
        EditProfileSubmitSuccess(profile: saved),
      ],
      verify: (_) => verify(() => updateProfile(any())).called(1),
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'is ignored after saving',
      build: buildBloc,
      seed: () => const EditProfileSubmitSuccess(profile: saved),
      act: (bloc) => bloc.add(submitted),
      expect: () => const <EditProfileState>[],
      verify: (_) => verifyNever(() => updateProfile(any())),
    );

    blocTest<EditProfileBloc, EditProfileState>(
      'is ignored before the profile is loaded',
      build: buildBloc,
      act: (bloc) => bloc.add(submitted),
      expect: () => const <EditProfileState>[],
      verify: (_) => verifyNever(() => updateProfile(any())),
    );
  });

  group('hasPhoto', () {
    test('is true for a saved photo and for a picked one', () {
      expect(const EditProfileReady(profile: profile).hasPhoto, isTrue);
      expect(
        EditProfileReady(profile: noPhoto, newAvatar: image).hasPhoto,
        isTrue,
      );
    });

    test('is false without a photo or after removing it', () {
      expect(const EditProfileReady(profile: noPhoto).hasPhoto, isFalse);
      expect(
        const EditProfileReady(profile: profile, avatarRemoved: true).hasPhoto,
        isFalse,
      );
    });
  });
}
