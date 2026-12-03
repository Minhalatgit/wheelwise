import '../../../../core/usecase/usecase.dart';
import '../entities/auth_user.dart';
import '../repositories/auth_repository.dart';

/// The signed-in user (`null` when signed out), now and after every change.
class WatchAuthUser implements StreamUseCase<AuthUser?, NoParams> {
  const WatchAuthUser(this._repository);

  final AuthRepository _repository;

  @override
  Stream<AuthUser?> call(NoParams params) => _repository.watchAuthUser();
}
