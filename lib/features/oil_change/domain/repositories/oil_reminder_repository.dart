import '../../../../core/result/result.dart';
import '../entities/oil_reminder.dart';

/// Local notifications on this device.
abstract interface class OilReminderRepository {
  /// Asks for the notification permission; `true` when allowed.
  Future<Result<bool>> requestPermission();

  Future<Result<bool>> hasPermission();

  /// Shows [reminder] now, unless it was already shown for its cycle.
  Future<Result<void>> showOnce(OilReminder reminder);

  /// Schedules [reminder] for [at] (device local time), replacing the
  /// vehicle's previous one of the same kind.
  Future<Result<void>> schedule(OilReminder reminder, DateTime at);

  Future<Result<void>> cancel(String vehicleId, OilReminderKind kind);

  /// Cancels the reminders of every vehicle not in [vehicleIds].
  Future<Result<void>> retainOnly(Set<String> vehicleIds);
}
