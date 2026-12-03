part of 'profile_bloc.dart';

sealed class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

final class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

final class ProfileLoadInProgress extends ProfileState {
  const ProfileLoadInProgress();
}

final class ProfileLoadFailure extends ProfileState {
  const ProfileLoadFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// A profile is on screen.
sealed class ProfileLoaded extends ProfileState {
  const ProfileLoaded(this.profile);

  final Profile profile;

  @override
  List<Object?> get props => [profile];
}

final class ProfileLoadSuccess extends ProfileLoaded {
  const ProfileLoadSuccess(super.profile);
}

/// Reloading failed; [profile] is the one already shown.
final class ProfileRefreshFailure extends ProfileLoaded {
  const ProfileRefreshFailure({required Profile profile, required this.failure})
    : super(profile);

  final Failure failure;

  @override
  List<Object?> get props => [profile, failure];
}
