import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/result/result.dart';
import '../entities/profile.dart';

abstract interface class ProfileRepository {
  /// The signed-in user's profile, with a signed URL for the photo.
  Future<Result<Profile>> getProfile();

  /// Saves [fullName], [phone] and [city] (`null` clears a value) and
  /// returns the updated profile.
  ///
  /// When [newAvatar] is given it is uploaded first and becomes the photo.
  /// Otherwise, when [removeAvatar] is `true`, the photo is removed.
  Future<Result<Profile>> updateProfile({
    required String fullName,
    String? phone,
    String? city,
    PickedImage? newAvatar,
    bool removeAvatar = false,
  });
}
