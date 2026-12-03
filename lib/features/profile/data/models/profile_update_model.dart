/// The columns of `profiles` that Edit profile changes.
final class ProfileUpdateModel {
  const ProfileUpdateModel({
    required this.fullName,
    this.phone,
    this.city,
    this.avatarPath,
    this.updatesAvatar = false,
  });

  final String fullName;
  final String? phone;
  final String? city;

  /// The new photo path; `null` with [updatesAvatar] removes the photo.
  final String? avatarPath;

  /// Whether `avatar_path` is written at all. When `false` the photo is
  /// left unchanged.
  final bool updatesAvatar;

  Map<String, dynamic> toJson() => {
    'full_name': fullName,
    'phone': phone,
    'city': city,
    if (updatesAvatar) 'avatar_path': avatarPath,
  };
}
