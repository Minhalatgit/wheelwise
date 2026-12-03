import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/push_repository.dart';

class RegisterDevice implements UseCase<void, NoParams> {
  const RegisterDevice(this._repository);

  final PushRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.registerDevice();
}
