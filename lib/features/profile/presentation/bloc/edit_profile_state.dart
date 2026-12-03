part of 'edit_profile_bloc.dart';

sealed class EditProfileState extends Equatable {
  const EditProfileState();

  @override
  List<Object?> get props => [];
}

final class EditProfileInitial extends EditProfileState {
  const EditProfileInitial();
}

final class EditProfileLoadInProgress extends EditProfileState {
  const EditProfileLoadInProgress();
}

final class EditProfileLoadFailure extends EditProfileState {
  const EditProfileLoadFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// The form is shown for [profile]. Every state from here on carries the
/// pending photo change: a [newAvatar] to upload, or [avatarRemoved].
sealed class EditProfileEditing extends EditProfileState {
  const EditProfileEditing({
    required this.profile,
    this.newAvatar,
    this.avatarRemoved = false,
  });

  final Profile profile;
  final PickedImage? newAvatar;
  final bool avatarRemoved;

  /// Whether the form currently shows a photo (saved or newly picked).
  bool get hasPhoto =>
      newAvatar != null || (profile.avatarUrl != null && !avatarRemoved);

  @override
  List<Object?> get props => [profile, newAvatar, avatarRemoved];
}

final class EditProfileReady extends EditProfileEditing {
  const EditProfileReady({
    required super.profile,
    super.newAvatar,
    super.avatarRemoved,
  });
}

/// Picking a photo failed (e.g. photo access denied).
final class EditProfilePhotoFailure extends EditProfileEditing {
  const EditProfilePhotoFailure({
    required super.profile,
    super.newAvatar,
    super.avatarRemoved,
    required this.failure,
  });

  final Failure failure;

  @override
  List<Object?> get props => [...super.props, failure];
}

final class EditProfileSubmitInProgress extends EditProfileEditing {
  const EditProfileSubmitInProgress({
    required super.profile,
    super.newAvatar,
    super.avatarRemoved,
  });
}

/// Saved; [profile] is the updated profile.
final class EditProfileSubmitSuccess extends EditProfileEditing {
  const EditProfileSubmitSuccess({required super.profile});
}

final class EditProfileSubmitFailure extends EditProfileEditing {
  const EditProfileSubmitFailure({
    required super.profile,
    super.newAvatar,
    super.avatarRemoved,
    required this.failure,
  });

  final Failure failure;

  @override
  List<Object?> get props => [...super.props, failure];
}
