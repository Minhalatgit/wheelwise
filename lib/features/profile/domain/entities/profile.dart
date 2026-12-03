import 'package:equatable/equatable.dart';

/// The signed-in user's profile.
final class Profile extends Equatable {
  const Profile({
    required this.id,
    required this.email,
    required this.fullName,
    this.phone,
    this.city,
    this.avatarPath,
    this.avatarUrl,
  });

  /// Longest values the database accepts, in Unicode code points.
  static const int maxFullNameLength = 100;
  static const int maxPhoneLength = 20;
  static const int maxCityLength = 60;

  /// The auth user's id.
  final String id;

  /// The sign-in email. Read-only in v1.
  final String email;
  final String fullName;
  final String? phone;
  final String? city;

  /// Storage path of the photo in the `avatars` bucket. Never a URL.
  final String? avatarPath;

  /// A short-lived signed URL for showing the photo, or `null` without one
  /// (or when the URL could not be created).
  final String? avatarUrl;

  @override
  List<Object?> get props => [
    id,
    email,
    fullName,
    phone,
    city,
    avatarPath,
    avatarUrl,
  ];
}
