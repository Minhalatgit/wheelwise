import '../../domain/entities/profile.dart';

/// A row of the `profiles` table, plus the email from the auth user (the
/// table has no email column).
final class ProfileModel {
  const ProfileModel({
    required this.id,
    required this.email,
    required this.fullName,
    this.phone,
    this.city,
    this.avatarPath,
  });

  factory ProfileModel.fromJson(
    Map<String, dynamic> json, {
    required String email,
  }) => ProfileModel(
    id: json['id'] as String,
    email: email,
    fullName: json['full_name'] as String? ?? '',
    phone: json['phone'] as String?,
    city: json['city'] as String?,
    avatarPath: json['avatar_path'] as String?,
  );

  final String id;
  final String email;
  final String fullName;
  final String? phone;
  final String? city;
  final String? avatarPath;

  /// The table's columns; [email] is not one of them.
  Map<String, dynamic> toJson() => {
    'id': id,
    'full_name': fullName,
    'phone': phone,
    'city': city,
    'avatar_path': avatarPath,
  };

  /// [avatarUrl] is the signed URL the repository created for [avatarPath].
  Profile toEntity({String? avatarUrl}) => Profile(
    id: id,
    email: email,
    fullName: fullName,
    phone: phone,
    city: city,
    avatarPath: avatarPath,
    avatarUrl: avatarUrl,
  );
}
