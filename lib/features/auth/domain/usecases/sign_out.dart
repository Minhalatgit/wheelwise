import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../push/domain/repositories/push_repository.dart';
import '../repositories/auth_repository.dart';

class SignOut implements UseCase<void, NoParams> {
  const SignOut(this._repository, this._push);

  final AuthRepository _repository;
  final PushRepository _push;

  /// The device is unregistered first, while the session still allows it.
  /// A failure there doesn't keep the user signed in.
  @override
  Future<Result<void>> call(NoParams params) async {
    await _push.unregisterDevice();
    return _repository.signOut();
  }
}
