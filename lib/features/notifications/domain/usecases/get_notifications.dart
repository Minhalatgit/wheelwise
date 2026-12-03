import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/app_notification.dart';
import '../repositories/notification_repository.dart';

class GetNotifications implements UseCase<List<AppNotification>, NoParams> {
  const GetNotifications(this._repository);

  final NotificationRepository _repository;

  @override
  Future<Result<List<AppNotification>>> call(NoParams params) =>
      _repository.getNotifications();
}
