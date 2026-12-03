import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/error/exceptions.dart';

/// Remembers which reminders this device has shown or scheduled.
abstract interface class OilReminderLocalDataSource {
  /// The cycle already shown for [key], or `null`.
  Future<String?> getShownCycle(String key);

  Future<void> setShownCycle(String key, String? cycle);

  /// Vehicles that may have a notification shown or scheduled.
  Future<Set<String>> getVehicleIds();

  Future<void> setVehicleIds(Set<String> ids);
}

final class OilReminderLocalDataSourceImpl
    implements OilReminderLocalDataSource {
  const OilReminderLocalDataSourceImpl(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const _cyclePrefix = 'oil_reminder_cycle_';
  static const _vehiclesKey = 'oil_reminder_vehicles';

  @override
  Future<String?> getShownCycle(String key) =>
      _guard(() => _preferences.getString('$_cyclePrefix$key'));

  @override
  Future<void> setShownCycle(String key, String? cycle) => _guard(
    () => cycle == null
        ? _preferences.remove('$_cyclePrefix$key')
        : _preferences.setString('$_cyclePrefix$key', cycle),
  );

  @override
  Future<Set<String>> getVehicleIds() =>
      _guard(() async => {...?await _preferences.getStringList(_vehiclesKey)});

  @override
  Future<void> setVehicleIds(Set<String> ids) =>
      _guard(() => _preferences.setStringList(_vehiclesKey, ids.toList()));

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (e) {
      throw CacheException(e.toString());
    }
  }
}
