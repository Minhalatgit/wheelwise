import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/profile.dart';
import '../../domain/usecases/get_profile.dart';

part 'profile_event.dart';
part 'profile_state.dart';

/// The Profile tab's header: the user's photo, name and email.
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc({required this._getProfile}) : super(const ProfileInitial()) {
    on<ProfileRequested>(_onRequested);
    on<ProfileRefreshed>(_onRefreshed);
  }

  final GetProfile _getProfile;

  Future<void> _onRequested(
    ProfileRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(const ProfileLoadInProgress());
    final result = await _getProfile(const NoParams());
    switch (result) {
      case Success(:final data):
        emit(ProfileLoadSuccess(data));
      case Err(:final failure):
        emit(ProfileLoadFailure(failure));
    }
  }

  /// Keeps the current profile on screen while reloading; a failure keeps it
  /// too. Without a loaded profile this is a normal load.
  Future<void> _onRefreshed(
    ProfileRefreshed event,
    Emitter<ProfileState> emit,
  ) async {
    final current = state;
    if (current is! ProfileLoaded) {
      return _onRequested(const ProfileRequested(), emit);
    }
    final result = await _getProfile(const NoParams());
    switch (result) {
      case Success(:final data):
        emit(ProfileLoadSuccess(data));
      case Err(:final failure):
        emit(ProfileRefreshFailure(profile: current.profile, failure: failure));
    }
  }
}
