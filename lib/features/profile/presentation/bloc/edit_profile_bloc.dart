import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/media/domain/entities/image_source_type.dart';
import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/media/domain/usecases/pick_image.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/profile.dart';
import '../../domain/usecases/get_profile.dart';
import '../../domain/usecases/update_profile.dart';

part 'edit_profile_event.dart';
part 'edit_profile_state.dart';

/// The Edit profile form. Name, phone and city live in the page's
/// controllers; the Bloc holds the loaded profile, the pending photo change
/// and the submit status. Nothing is uploaded until Save.
class EditProfileBloc extends Bloc<EditProfileEvent, EditProfileState> {
  EditProfileBloc({
    required this._getProfile,
    required this._updateProfile,
    required this._pickImage,
  }) : super(const EditProfileInitial()) {
    on<EditProfileStarted>(_onStarted, transformer: droppable());
    on<EditProfilePhotoPicked>(_onPhotoPicked, transformer: droppable());
    on<EditProfilePhotoRemoved>(_onPhotoRemoved);
    on<EditProfileSubmitted>(_onSubmitted, transformer: droppable());
  }

  final GetProfile _getProfile;
  final UpdateProfile _updateProfile;
  final PickImage _pickImage;

  Future<void> _onStarted(
    EditProfileStarted event,
    Emitter<EditProfileState> emit,
  ) async {
    emit(const EditProfileLoadInProgress());
    final result = await _getProfile(const NoParams());
    switch (result) {
      case Success(:final data):
        emit(EditProfileReady(profile: data));
      case Err(:final failure):
        emit(EditProfileLoadFailure(failure));
    }
  }

  Future<void> _onPhotoPicked(
    EditProfilePhotoPicked event,
    Emitter<EditProfileState> emit,
  ) async {
    final current = state;
    if (current is! EditProfileEditing) return;
    final result = await _pickImage(PickImageParams(event.source));
    switch (result) {
      case Success(:final data?):
        emit(EditProfileReady(profile: current.profile, newAvatar: data));
      case Success():
        // Cancelled: keep the current choice.
        break;
      case Err(:final failure):
        emit(
          EditProfilePhotoFailure(
            profile: current.profile,
            newAvatar: current.newAvatar,
            avatarRemoved: current.avatarRemoved,
            failure: failure,
          ),
        );
    }
  }

  void _onPhotoRemoved(
    EditProfilePhotoRemoved event,
    Emitter<EditProfileState> emit,
  ) {
    final current = state;
    if (current is! EditProfileEditing) return;
    emit(
      EditProfileReady(
        profile: current.profile,
        // A photo picked in this session is simply dropped; only a saved
        // photo needs removing on Save.
        avatarRemoved: current.profile.avatarPath != null,
      ),
    );
  }

  Future<void> _onSubmitted(
    EditProfileSubmitted event,
    Emitter<EditProfileState> emit,
  ) async {
    final current = state;
    if (current is! EditProfileEditing ||
        current is EditProfileSubmitInProgress ||
        current is EditProfileSubmitSuccess) {
      return;
    }
    emit(
      EditProfileSubmitInProgress(
        profile: current.profile,
        newAvatar: current.newAvatar,
        avatarRemoved: current.avatarRemoved,
      ),
    );

    final result = await _updateProfile(
      UpdateProfileParams(
        fullName: event.fullName,
        phone: event.phone,
        city: event.city,
        newAvatar: current.newAvatar,
        removeAvatar: current.avatarRemoved,
      ),
    );
    switch (result) {
      case Success(:final data):
        emit(EditProfileSubmitSuccess(profile: data));
      case Err(:final failure):
        emit(
          EditProfileSubmitFailure(
            profile: current.profile,
            newAvatar: current.newAvatar,
            avatarRemoved: current.avatarRemoved,
            failure: failure,
          ),
        );
    }
  }
}
