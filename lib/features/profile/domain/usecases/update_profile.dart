import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/profile.dart';
import '../repositories/profile_repository.dart';

/// Saves the profile form: name, phone, city and an optional photo change.
///
/// Values are trimmed; a blank phone or city is saved as none. An empty
/// name, or any value longer than the database allows (counted in code
/// points, like Postgres `char_length`), fails with
/// [ValidationReason.invalidInput] without calling the backend.
class UpdateProfile implements UseCase<Profile, UpdateProfileParams> {
  const UpdateProfile(this._repository);

  final ProfileRepository _repository;

  @override
  Future<Result<Profile>> call(UpdateProfileParams params) async {
    final fullName = params.fullName.trim();
    final phone = _blankToNull(params.phone);
    final city = _blankToNull(params.city);

    if (fullName.isEmpty ||
        _tooLong(fullName, Profile.maxFullNameLength) ||
        _tooLong(phone, Profile.maxPhoneLength) ||
        _tooLong(city, Profile.maxCityLength)) {
      return const Err(ValidationFailure(ValidationReason.invalidInput));
    }

    return _repository.updateProfile(
      fullName: fullName,
      phone: phone,
      city: city,
      newAvatar: params.newAvatar,
      removeAvatar: params.newAvatar == null && params.removeAvatar,
    );
  }

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static bool _tooLong(String? value, int max) =>
      value != null && value.runes.length > max;
}

final class UpdateProfileParams extends Equatable {
  const UpdateProfileParams({
    required this.fullName,
    this.phone,
    this.city,
    this.newAvatar,
    this.removeAvatar = false,
  });

  final String fullName;
  final String? phone;
  final String? city;

  /// A newly picked photo to upload, or `null` to keep the current one.
  final PickedImage? newAvatar;

  /// Remove the current photo. Ignored when [newAvatar] is given.
  final bool removeAvatar;

  @override
  List<Object?> get props => [fullName, phone, city, newAvatar, removeAvatar];
}
