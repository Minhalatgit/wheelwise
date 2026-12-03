part of 'edit_profile_bloc.dart';

sealed class EditProfileEvent extends Equatable {
  const EditProfileEvent();

  @override
  List<Object?> get props => [];
}

/// The page opened (and Retry after a failed load).
final class EditProfileStarted extends EditProfileEvent {
  const EditProfileStarted();
}

/// The user chose where to take a new photo from.
final class EditProfilePhotoPicked extends EditProfileEvent {
  const EditProfilePhotoPicked(this.source);

  final ImageSourceType source;

  @override
  List<Object?> get props => [source];
}

/// The user tapped Remove photo.
final class EditProfilePhotoRemoved extends EditProfileEvent {
  const EditProfilePhotoRemoved();
}

/// The user tapped Save with a valid form.
final class EditProfileSubmitted extends EditProfileEvent {
  const EditProfileSubmitted({
    required this.fullName,
    required this.phone,
    required this.city,
  });

  final String fullName;
  final String phone;
  final String city;

  @override
  List<Object?> get props => [fullName, phone, city];
}
