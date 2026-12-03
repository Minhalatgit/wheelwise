import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/supabase_guard.dart';
import '../models/profile_model.dart';
import '../models/profile_update_model.dart';

abstract interface class ProfileRemoteDataSource {
  /// The signed-in user's `profiles` row.
  ///
  /// Throws an [AuthenticationException] when no user is signed in.
  Future<ProfileModel> getProfile();

  /// Updates the signed-in user's row and returns it.
  Future<ProfileModel> updateProfile(ProfileUpdateModel update);

  /// Uploads the photo to `avatars/<uid>/avatar.jpg`, replacing any earlier
  /// one, and returns that storage path.
  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String mimeType,
  });

  /// Removes every file in the signed-in user's `avatars` folder.
  Future<void> deleteAvatar();

  /// A signed URL for showing the photo at [path], valid for one hour.
  Future<String> createAvatarUrl(String path);
}

final class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  const ProfileRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  static const _table = 'profiles';
  static const _bucket = 'avatars';
  static const _avatarFileName = 'avatar.jpg';
  static const _signedUrlSeconds = 3600;

  User _currentUser() {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthenticationException('Not signed in');
    return user;
  }

  @override
  Future<ProfileModel> getProfile() => guardSupabase(() async {
    final user = _currentUser();
    final row = await _client.from(_table).select().eq('id', user.id).single();
    return ProfileModel.fromJson(row, email: user.email ?? '');
  });

  @override
  Future<ProfileModel> updateProfile(ProfileUpdateModel update) =>
      guardSupabase(() async {
        final user = _currentUser();
        final row = await _client
            .from(_table)
            .update(update.toJson())
            .eq('id', user.id)
            .select()
            .single();
        return ProfileModel.fromJson(row, email: user.email ?? '');
      });

  @override
  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String mimeType,
  }) => guardSupabase(() async {
    final path = '${_currentUser().id}/$_avatarFileName';
    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType, upsert: true),
        );
    return path;
  });

  @override
  Future<void> deleteAvatar() => guardSupabase(() async {
    final folder = _currentUser().id;
    final files = await _client.storage.from(_bucket).list(path: folder);
    if (files.isEmpty) return;
    await _client.storage.from(_bucket).remove([
      for (final file in files) '$folder/${file.name}',
    ]);
  });

  @override
  Future<String> createAvatarUrl(String path) => guardSupabase(
    () =>
        _client.storage.from(_bucket).createSignedUrl(path, _signedUrlSeconds),
  );
}
