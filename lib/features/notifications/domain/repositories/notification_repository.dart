import '../../../../core/result/result.dart';
import '../entities/app_notification.dart';

abstract interface class NotificationRepository {
  /// The user's most recent notifications, newest first.
  Future<Result<List<AppNotification>>> getNotifications();

  Future<Result<int>> getUnreadCount();

  Future<Result<void>> markRead(String id);

  Future<Result<void>> markAllRead();
}
