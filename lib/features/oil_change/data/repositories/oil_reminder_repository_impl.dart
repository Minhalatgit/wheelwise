import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/oil_reminder.dart';
import '../../domain/repositories/oil_reminder_repository.dart';
import '../datasources/local_notification_data_source.dart';
import '../datasources/oil_reminder_local_data_source.dart';

final class OilReminderRepositoryImpl implements OilReminderRepository {
  const OilReminderRepositoryImpl(this._notifications, this._local);

  final LocalNotificationDataSource _notifications;
  final OilReminderLocalDataSource _local;

  /// A stable 31-bit notification id (FNV-1a), the same after a restart.
  static int notificationId(String vehicleId, OilReminderKind kind) {
    var hash = 0x811c9dc5;
    for (final unit in '$vehicleId:${kind.name}'.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }

  static String _key(String vehicleId, OilReminderKind kind) =>
      '${vehicleId}_${kind.name}';

  @override
  Future<Result<bool>> requestPermission() =>
      guardResult(_notifications.requestPermission);

  @override
  Future<Result<bool>> hasPermission() =>
      guardResult(_notifications.hasPermission);

  @override
  Future<Result<void>> showOnce(OilReminder reminder) => guardResult(() async {
    final key = _key(reminder.vehicleId, reminder.kind);
    if (await _local.getShownCycle(key) == reminder.cycle) return;
    await _track(reminder.vehicleId);
    await _notifications.show(
      id: notificationId(reminder.vehicleId, reminder.kind),
      title: reminder.title,
      body: reminder.body,
      channelName: reminder.channelName,
    );
    await _local.setShownCycle(key, reminder.cycle);
  });

  @override
  Future<Result<void>> schedule(OilReminder reminder, DateTime at) =>
      guardResult(() async {
        await _track(reminder.vehicleId);
        await _notifications.schedule(
          id: notificationId(reminder.vehicleId, reminder.kind),
          title: reminder.title,
          body: reminder.body,
          channelName: reminder.channelName,
          at: at,
        );
      });

  /// The shown cycle is kept, so switching a reminder off and on again in
  /// the same cycle doesn't repeat it.
  @override
  Future<Result<void>> cancel(String vehicleId, OilReminderKind kind) =>
      guardResult(() => _notifications.cancel(notificationId(vehicleId, kind)));

  @override
  Future<Result<void>> retainOnly(Set<String> vehicleIds) =>
      guardResult(() async {
        final tracked = await _local.getVehicleIds();
        final removed = tracked.difference(vehicleIds);
        if (removed.isEmpty) return;
        for (final id in removed) {
          for (final kind in OilReminderKind.values) {
            await _notifications.cancel(notificationId(id, kind));
            await _local.setShownCycle(_key(id, kind), null);
          }
        }
        await _local.setVehicleIds(tracked.difference(removed));
      });

  Future<void> _track(String vehicleId) async {
    final tracked = await _local.getVehicleIds();
    if (!tracked.contains(vehicleId)) {
      await _local.setVehicleIds({...tracked, vehicleId});
    }
  }
}
