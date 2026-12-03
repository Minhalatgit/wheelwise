import '../../../../core/usecase/usecase.dart';
import '../repositories/push_repository.dart';

class WatchDeviceIds implements StreamUseCase<String, NoParams> {
  const WatchDeviceIds(this._repository);

  final PushRepository _repository;

  @override
  Stream<String> call(NoParams params) => _repository.watchDeviceIds();
}
