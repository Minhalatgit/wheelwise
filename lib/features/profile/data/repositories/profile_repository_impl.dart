import 'dart:developer';

import '../../../../core/error/repository_guard.dart';
import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_data_source.dart';
import '../models/profile_model.dart';
import '../models/profile_update_model.dart';

final class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._remote);

  final ProfileRemoteDataSource _remote;

  @override
  Future<Result<Profile>> getProfile() =>
      guardResult(() async => _withAvatarUrl(await _remote.getProfile()));

  @override
  Future<Result<Profile>> updateProfile({
    required String fullName,
    String? phone,
    String? city,
    PickedImage? newAvatar,
    bool removeAvatar = false,
  }) => guardResult(() async {
    if (newAvatar != null) {
      final path = await _remote.uploadAvatar(
        bytes: newAvatar.bytes,
        mimeType: newAvatar.mimeType,
      );
      final model = await _remote.updateProfile(
        ProfileUpdateModel(
          fullName: fullName,
          phone: phone,
          city: city,
          avatarPath: path,
          updatesAvatar: true,
        ),
      );
      return _withAvatarUrl(model);
    }

    final model = await _remote.updateProfile(
      ProfileUpdateModel(
        fullName: fullName,
        phone: phone,
        city: city,
        updatesAvatar: removeAvatar,
      ),
    );
    if (removeAvatar) await _deleteAvatarQuietly();
    return _withAvatarUrl(model);
  });

  /// A photo that can't be signed (e.g. the file is missing) shouldn't hide
  /// the whole profile: the page falls back to initials.
  Future<Profile> _withAvatarUrl(ProfileModel model) async {
    final path = model.avatarPath;
    if (path == null) return model.toEntity();
    try {
      return model.toEntity(avatarUrl: await _remote.createAvatarUrl(path));
    } on Exception catch (e, stackTrace) {
      log('Could not sign avatar URL', error: e, stackTrace: stackTrace);
      return model.toEntity();
    }
  }

  /// The profile no longer points at the file, so a failed delete only
  /// leaves an unused file behind; it is logged, not reported.
  Future<void> _deleteAvatarQuietly() async {
    try {
      await _remote.deleteAvatar();
    } on Exception catch (e, stackTrace) {
      log('Could not delete removed avatar', error: e, stackTrace: stackTrace);
    }
  }
}
