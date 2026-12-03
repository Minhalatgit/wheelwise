import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/domain/entities/picked_image.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/profile/data/models/profile_model.dart';
import 'package:wheelwise/features/profile/data/models/profile_update_model.dart';
import 'package:wheelwise/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:wheelwise/features/profile/domain/entities/profile.dart';

import '../../../../helpers/mocks/profile_mocks.dart';

void main() {
  late MockProfileRemoteDataSource remote;
  late ProfileRepositoryImpl repository;

  const path = 'u1/avatar.jpg';
  const url = 'https://signed/avatar';
  final image = PickedImage(
    bytes: Uint8List.fromList([1, 2, 3]),
    fileName: 'me.png',
    mimeType: 'image/png',
  );

  ProfileModel row({String? avatarPath}) => ProfileModel(
    id: 'u1',
    email: 'ali@example.com',
    fullName: 'Ali',
    phone: '0300 1234567',
    city: 'Karachi',
    avatarPath: avatarPath,
  );

  Profile entity({String? avatarPath, String? avatarUrl}) => Profile(
    id: 'u1',
    email: 'ali@example.com',
    fullName: 'Ali',
    phone: '0300 1234567',
    city: 'Karachi',
    avatarPath: avatarPath,
    avatarUrl: avatarUrl,
  );

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(const ProfileUpdateModel(fullName: ''));
  });

  setUp(() {
    remote = MockProfileRemoteDataSource();
    repository = ProfileRepositoryImpl(remote);
    when(() => remote.createAvatarUrl(any())).thenAnswer((_) async => url);
    when(() => remote.deleteAvatar()).thenAnswer((_) async {});
  });

  ProfileUpdateModel capturedUpdate() =>
      verify(() => remote.updateProfile(captureAny())).captured.single
          as ProfileUpdateModel;

  group('getProfile', () {
    test('without a photo returns the profile without a URL', () async {
      when(() => remote.getProfile()).thenAnswer((_) async => row());

      expect(await repository.getProfile(), Success(entity()));
      verifyNever(() => remote.createAvatarUrl(any()));
    });

    test('with a photo adds a signed URL', () async {
      when(() => remote.getProfile())
          .thenAnswer((_) async => row(avatarPath: path));

      expect(
        await repository.getProfile(),
        Success(entity(avatarPath: path, avatarUrl: url)),
      );
      verify(() => remote.createAvatarUrl(path)).called(1);
    });

    test('still returns the profile when the URL cannot be signed', () async {
      when(() => remote.getProfile())
          .thenAnswer((_) async => row(avatarPath: path));
      when(() => remote.createAvatarUrl(any()))
          .thenThrow(const NotFoundException());

      expect(await repository.getProfile(), Success(entity(avatarPath: path)));
    });

    for (final (exception, failure) in [
      (const NetworkException(), const NetworkFailure()),
      (const AuthenticationException(), const AuthenticationFailure()),
      (const NotFoundException(), const NotFoundFailure()),
      (const PermissionException(), const PermissionFailure()),
      (const ServerException(), const ServerFailure()),
    ]) {
      test('${exception.runtimeType} → ${failure.runtimeType}', () async {
        when(() => remote.getProfile()).thenThrow(exception);

        expect(await repository.getProfile(), Err<Profile>(failure));
      });
    }
  });

  group('updateProfile', () {
    test('saves the fields and keeps the photo', () async {
      when(() => remote.updateProfile(any()))
          .thenAnswer((_) async => row(avatarPath: path));

      final result = await repository.updateProfile(
        fullName: 'Ali',
        phone: '0300 1234567',
        city: 'Karachi',
      );

      expect(result, Success(entity(avatarPath: path, avatarUrl: url)));
      final update = capturedUpdate();
      expect(update.fullName, 'Ali');
      expect(update.phone, '0300 1234567');
      expect(update.city, 'Karachi');
      expect(update.updatesAvatar, isFalse);
      verifyNever(
        () => remote.uploadAvatar(
          bytes: any(named: 'bytes'),
          mimeType: any(named: 'mimeType'),
        ),
      );
      verifyNever(() => remote.deleteAvatar());
    });

    test('uploads a new photo, then saves its path', () async {
      when(
        () => remote.uploadAvatar(
          bytes: any(named: 'bytes'),
          mimeType: any(named: 'mimeType'),
        ),
      ).thenAnswer((_) async => path);
      when(() => remote.updateProfile(any()))
          .thenAnswer((_) async => row(avatarPath: path));

      final result = await repository.updateProfile(
        fullName: 'Ali',
        newAvatar: image,
      );

      expect(result, Success(entity(avatarPath: path, avatarUrl: url)));
      verify(
        () => remote.uploadAvatar(bytes: image.bytes, mimeType: 'image/png'),
      ).called(1);
      final update = capturedUpdate();
      expect(update.updatesAvatar, isTrue);
      expect(update.avatarPath, path);
    });

    test('a failed upload saves nothing', () async {
      when(
        () => remote.uploadAvatar(
          bytes: any(named: 'bytes'),
          mimeType: any(named: 'mimeType'),
        ),
      ).thenThrow(const RateLimitException());

      expect(
        await repository.updateProfile(fullName: 'Ali', newAvatar: image),
        const Err<Profile>(RateLimitFailure()),
      );
      verifyNever(() => remote.updateProfile(any()));
    });

    test('removing the photo clears the path, then deletes the file', () async {
      when(() => remote.updateProfile(any())).thenAnswer((_) async => row());

      final result = await repository.updateProfile(
        fullName: 'Ali',
        removeAvatar: true,
      );

      expect(result, Success(entity()));
      final update = capturedUpdate();
      expect(update.updatesAvatar, isTrue);
      expect(update.avatarPath, isNull);
      verify(() => remote.deleteAvatar()).called(1);
    });

    test('a failed file delete still counts as removed', () async {
      when(() => remote.updateProfile(any())).thenAnswer((_) async => row());
      when(() => remote.deleteAvatar()).thenThrow(const ServerException());

      expect(
        await repository.updateProfile(fullName: 'Ali', removeAvatar: true),
        Success(entity()),
      );
    });

    test('keeps the file when saving the removal fails', () async {
      when(() => remote.updateProfile(any()))
          .thenThrow(const PermissionException());

      expect(
        await repository.updateProfile(fullName: 'Ali', removeAvatar: true),
        const Err<Profile>(PermissionFailure()),
      );
      verifyNever(() => remote.deleteAvatar());
    });

    test('maps a failed save', () async {
      when(() => remote.updateProfile(any()))
          .thenThrow(const ServerException());

      expect(
        await repository.updateProfile(fullName: 'Ali'),
        const Err<Profile>(ServerFailure()),
      );
    });

    test('unknown exceptions become UnexpectedFailure', () async {
      when(() => remote.updateProfile(any()))
          .thenThrow(const FormatException('bad'));

      final result = await repository.updateProfile(fullName: 'Ali');

      expect(result, isA<Err<Profile>>());
      expect((result as Err).failure, isA<UnexpectedFailure>());
    });
  });
}
