import '../../../../core/usecase/usecase.dart';
import '../entities/push_message.dart';
import '../repositories/push_repository.dart';

class WatchForegroundPushes implements StreamUseCase<PushMessage, NoParams> {
  const WatchForegroundPushes(this._repository);

  final PushRepository _repository;

  @override
  Stream<PushMessage> call(NoParams params) =>
      _repository.watchForegroundMessages();
}
