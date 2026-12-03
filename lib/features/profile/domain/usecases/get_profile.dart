import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/profile.dart';
import '../repositories/profile_repository.dart';

/// Loads the signed-in user's profile.
class GetProfile implements UseCase<Profile, NoParams> {
  const GetProfile(this._repository);

  final ProfileRepository _repository;

  @override
  Future<Result<Profile>> call(NoParams params) => _repository.getProfile();
}
