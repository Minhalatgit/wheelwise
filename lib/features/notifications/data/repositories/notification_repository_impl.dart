import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/notification_remote_data_source.dart';

final class NotificationRepositoryImpl implements NotificationRepository {
  const NotificationRepositoryImpl(this._remote);

  final NotificationRemoteDataSource _remote;

  @override
  Future<Result<List<AppNotification>>> getNotifications() => guardResult(
    () async => [
      for (final model in await _remote.getNotifications()) model.toEntity(),
    ],
  );

  @override
  Future<Result<int>> getUnreadCount() => guardResult(_remote.getUnreadCount);

  @override
  Future<Result<void>> markRead(String id) =>
      guardResult(() => _remote.markRead(id));

  @override
  Future<Result<void>> markAllRead() => guardResult(_remote.markAllRead);
}
