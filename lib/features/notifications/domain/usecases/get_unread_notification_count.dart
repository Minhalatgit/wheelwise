import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/notification_repository.dart';

class GetUnreadNotificationCount implements UseCase<int, NoParams> {
  const GetUnreadNotificationCount(this._repository);

  final NotificationRepository _repository;

  @override
  Future<Result<int>> call(NoParams params) => _repository.getUnreadCount();
}
