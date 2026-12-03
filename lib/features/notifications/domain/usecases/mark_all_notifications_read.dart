import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/notification_repository.dart';

class MarkAllNotificationsRead implements UseCase<void, NoParams> {
  const MarkAllNotificationsRead(this._repository);

  final NotificationRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.markAllRead();
}
