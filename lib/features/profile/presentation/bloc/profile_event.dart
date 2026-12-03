part of 'profile_bloc.dart';

sealed class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

/// First load, and Retry after a failed load.
final class ProfileRequested extends ProfileEvent {
  const ProfileRequested();
}

/// Reload after Edit profile saved, or on pull-to-refresh.
final class ProfileRefreshed extends ProfileEvent {
  const ProfileRefreshed();
}
