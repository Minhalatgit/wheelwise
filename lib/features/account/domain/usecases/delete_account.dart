import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/account_repository.dart';

/// Permanently deletes the signed-in user's account. The auth stream then
/// reports the sign-out, and the router returns to Sign in.
class DeleteAccount implements UseCase<void, NoParams> {
  const DeleteAccount(this._repository);

  final AccountRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.deleteAccount();
}
