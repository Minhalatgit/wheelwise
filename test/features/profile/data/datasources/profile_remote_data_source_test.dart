@Tags(['integration'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:wheelwise/features/profile/data/models/profile_update_model.dart';
import 'package:wheelwise/features/profile/domain/entities/profile.dart';

import '../../../../helpers/supabase_test_user.dart';

/// Requires `supabase start` and the variables described in
/// `test/helpers/supabase_test_user.dart`.
void main() {
  final skip = LocalSupabase.skipReason;
  final bytes = Uint8List.fromList(List.filled(16, 1));
  final otherBytes = Uint8List.fromList(List.filled(16, 2));
  const bucket = 'avatars';

  Future<SupabaseClient> signedInUser({
    Map<String, Object?> metadata = const {'full_name': 'Ali Khan'},
  }) async {
    final client = await createSignedInTestUser(metadata: metadata);
    addTearDown(client.dispose);
    return client;
  }

  group('ProfileRemoteDataSourceImpl', skip: skip, () {
    test('reads the profile created at sign-up, with the email', () async {
      final client = await signedInUser(
        metadata: {'full_name': 'Ali Khan', 'phone': '0300 1234567'},
      );
      final user = client.auth.currentUser!;

      final profile = await ProfileRemoteDataSourceImpl(client).getProfile();

      expect(profile.id, user.id);
      expect(profile.email, user.email);
      expect(profile.fullName, 'Ali Khan');
      expect(profile.phone, '0300 1234567');
      expect(profile.city, isNull);
      expect(profile.avatarPath, isNull);
    });

    test('updates name, phone and city and returns the row', () async {
      final client = await signedInUser();
      final dataSource = ProfileRemoteDataSourceImpl(client);

      final updated = await dataSource.updateProfile(
        const ProfileUpdateModel(
          fullName: 'Ali Raza',
          phone: '0321 7654321',
          city: 'Lahore',
        ),
      );

      expect(updated.fullName, 'Ali Raza');
      expect(updated.phone, '0321 7654321');
      expect(updated.city, 'Lahore');
      expect(updated.email, client.auth.currentUser!.email);
      final again = await dataSource.getProfile();
      expect(again.city, 'Lahore');
    });

    test('clears phone and city', () async {
      final dataSource = ProfileRemoteDataSourceImpl(await signedInUser());
      await dataSource.updateProfile(
        const ProfileUpdateModel(fullName: 'A', phone: '0300', city: 'Quetta'),
      );

      final updated = await dataSource.updateProfile(
        const ProfileUpdateModel(fullName: 'A'),
      );

      expect(updated.phone, isNull);
      expect(updated.city, isNull);
    });

    test('accepts values at the length limits', () async {
      final dataSource = ProfileRemoteDataSourceImpl(await signedInUser());

      final updated = await dataSource.updateProfile(
        ProfileUpdateModel(
          fullName: '🚗' * Profile.maxFullNameLength,
          phone: '1' * Profile.maxPhoneLength,
          city: 'c' * Profile.maxCityLength,
        ),
      );

      expect(updated.city, hasLength(Profile.maxCityLength));
    });

    for (final (field, update) in [
      (
        'name',
        ProfileUpdateModel(fullName: 'a' * (Profile.maxFullNameLength + 1)),
      ),
      (
        'phone',
        ProfileUpdateModel(
          fullName: 'A',
          phone: '1' * (Profile.maxPhoneLength + 1),
        ),
      ),
      (
        'city',
        ProfileUpdateModel(
          fullName: 'A',
          city: 'c' * (Profile.maxCityLength + 1),
        ),
      ),
    ]) {
      test('rejects a $field over the limit with ServerException', () async {
        final dataSource = ProfileRemoteDataSourceImpl(await signedInUser());

        await expectLater(
          dataSource.updateProfile(update),
          throwsA(isA<ServerException>()),
        );
      });
    }

    test('uploads the photo to <uid>/avatar.jpg and links it', () async {
      final client = await signedInUser();
      final uid = client.auth.currentUser!.id;
      final dataSource = ProfileRemoteDataSourceImpl(client);

      final path = await dataSource.uploadAvatar(
        bytes: bytes,
        mimeType: 'image/png',
      );
      final updated = await dataSource.updateProfile(
        ProfileUpdateModel(
          fullName: 'Ali',
          avatarPath: path,
          updatesAvatar: true,
        ),
      );

      expect(path, '$uid/avatar.jpg');
      expect(updated.avatarPath, path);
      expect(
        await client.storage.from(bucket).download(path),
        orderedEquals(bytes),
      );
    });

    test('a second upload replaces the first photo', () async {
      final client = await signedInUser();
      final dataSource = ProfileRemoteDataSourceImpl(client);

      await dataSource.uploadAvatar(bytes: bytes, mimeType: 'image/jpeg');
      final path = await dataSource.uploadAvatar(
        bytes: otherBytes,
        mimeType: 'image/jpeg',
      );

      expect(
        await client.storage.from(bucket).download(path),
        orderedEquals(otherBytes),
      );
    });

    test('creates a signed URL for the photo', () async {
      final dataSource = ProfileRemoteDataSourceImpl(await signedInUser());
      final path = await dataSource.uploadAvatar(
        bytes: bytes,
        mimeType: 'image/jpeg',
      );

      final url = await dataSource.createAvatarUrl(path);

      expect(url, contains('/storage/v1/object/sign/$bucket/$path'));
      expect(url, contains('token='));
    });

    test('deleteAvatar empties the user folder', () async {
      final client = await signedInUser();
      final dataSource = ProfileRemoteDataSourceImpl(client);
      final path = await dataSource.uploadAvatar(
        bytes: bytes,
        mimeType: 'image/jpeg',
      );

      await dataSource.deleteAvatar();

      await expectLater(
        client.storage.from(bucket).download(path),
        throwsA(isA<StorageException>()),
      );
    });

    test('deleteAvatar without a photo does nothing', () async {
      final dataSource = ProfileRemoteDataSourceImpl(await signedInUser());

      await dataSource.deleteAvatar();
    });

    test('rejects file types the bucket does not allow', () async {
      final dataSource = ProfileRemoteDataSourceImpl(await signedInUser());

      await expectLater(
        dataSource.uploadAvatar(bytes: bytes, mimeType: 'application/pdf'),
        throwsA(isA<AppException>()),
      );
    });

    test('signed out → AuthenticationException', () async {
      final client = LocalSupabase.anonymousClient();
      addTearDown(client.dispose);
      final dataSource = ProfileRemoteDataSourceImpl(client);

      await expectLater(
        dataSource.getProfile(),
        throwsA(isA<AuthenticationException>()),
      );
      await expectLater(
        dataSource.uploadAvatar(bytes: bytes, mimeType: 'image/jpeg'),
        throwsA(isA<AuthenticationException>()),
      );
    });

    group('RLS', () {
      test("users cannot read another user's profile", () async {
        final owner = await signedInUser();
        final other = await signedInUser();

        expect(
          await other
              .from('profiles')
              .select()
              .eq('id', owner.auth.currentUser!.id),
          isEmpty,
        );
      });

      test("users cannot update another user's profile", () async {
        final owner = await signedInUser();
        final other = await signedInUser();
        final ownerId = owner.auth.currentUser!.id;

        final changed = await other
            .from('profiles')
            .update({'full_name': 'Hacked', 'avatar_path': '$ownerId/x.jpg'})
            .eq('id', ownerId)
            .select();

        expect(changed, isEmpty);
        final profile = await ProfileRemoteDataSourceImpl(owner).getProfile();
        expect(profile.fullName, 'Ali Khan');
        expect(profile.avatarPath, isNull);
      });

      test("users cannot read another user's photo", () async {
        final owner = await signedInUser();
        final other = await signedInUser();
        final path = await ProfileRemoteDataSourceImpl(owner)
            .uploadAvatar(bytes: bytes, mimeType: 'image/jpeg');

        await expectLater(
          other.storage.from(bucket).download(path),
          throwsA(isA<StorageException>()),
        );
        await expectLater(
          ProfileRemoteDataSourceImpl(other).createAvatarUrl(path),
          throwsA(isA<AppException>()),
        );
      });

      test("users cannot overwrite another user's photo", () async {
        final owner = await signedInUser();
        final other = await signedInUser();
        final path = await ProfileRemoteDataSourceImpl(owner)
            .uploadAvatar(bytes: bytes, mimeType: 'image/jpeg');

        await expectLater(
          other.storage
              .from(bucket)
              .uploadBinary(
                path,
                otherBytes,
                fileOptions: const FileOptions(upsert: true),
              ),
          throwsA(isA<StorageException>()),
        );
        expect(
          await owner.storage.from(bucket).download(path),
          orderedEquals(bytes),
        );
      });
    });
  });
}
