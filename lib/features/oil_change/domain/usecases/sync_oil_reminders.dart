import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/date_format.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../entities/oil_change_overview.dart';
import '../entities/oil_reminder.dart';
import '../entities/oil_reminder_texts.dart';
import '../repositories/oil_change_repository.dart';
import '../repositories/oil_reminder_repository.dart';

/// Brings this device's oil change notifications in line with each vehicle's
/// history, settings and odometer. Does nothing without the notification
/// permission (it is never asked for here).
class SyncOilReminders implements UseCase<void, SyncOilRemindersParams> {
  const SyncOilReminders(
    this._oilChanges,
    this._reminders,
    this._texts, {
    this._now = DateTime.now,
    this._pushSendsDistance = false,
  });

  final OilChangeRepository _oilChanges;
  final OilReminderRepository _reminders;
  final OilReminderTexts _texts;
  final DateTime Function() _now;

  /// Where push works, the server announces "due soon" by distance, so the
  /// device doesn't show it a second time.
  final bool _pushSendsDistance;

  /// Time of day a time-based reminder arrives.
  static const reminderHour = 9;

  @override
  Future<Result<void>> call(SyncOilRemindersParams params) async {
    final ids = params.allVehicleIds;
    if (ids != null) {
      if (await _reminders.retainOnly(ids) case Err(:final failure)) {
        return Err(failure);
      }
    }
    if (params.vehicles.isEmpty) return const Success(null);

    switch (await _reminders.hasPermission()) {
      case Err(:final failure):
        return Err(failure);
      case Success(data: false):
        return const Success(null);
      case Success():
        break;
    }

    // One vehicle failing must not stop the others.
    Result<void> result = const Success(null);
    for (final vehicle in params.vehicles) {
      switch (await _oilChanges.getOverview(vehicle.id)) {
        case Err(:final failure):
          result = Err(failure);
        case Success(:final data):
          for (final step in [
            await _syncDistance(vehicle, data),
            await _syncTime(vehicle, data),
          ]) {
            if (step is Err) result = step;
          }
      }
    }
    return result;
  }

  Future<Result<void>> _syncDistance(
    Vehicle vehicle,
    OilChangeOverview overview,
  ) {
    final due = overview.isDueSoon(
      odometerKm: vehicle.odometerKm,
      intervalKm: vehicle.oilIntervalKm,
    );
    if (!overview.settings.kmReminder || !due) {
      return _reminders.cancel(vehicle.id, OilReminderKind.distance);
    }
    if (_pushSendsDistance) return Future.value(const Success(null));
    return _reminders.showOnce(
      _reminder(
        vehicle,
        OilReminderKind.distance,
        cycle: overview.last!.id,
        body: _texts.distanceBody(
          overview.kmLeft(
            odometerKm: vehicle.odometerKm,
            intervalKm: vehicle.oilIntervalKm,
          )!,
        ),
      ),
    );
  }

  Future<Result<void>> _syncTime(Vehicle vehicle, OilChangeOverview overview) {
    final date = overview.timeDueDate;
    if (!overview.settings.timeReminder || date == null) {
      return _reminders.cancel(vehicle.id, OilReminderKind.time);
    }
    final at = DateTime(date.year, date.month, date.day, reminderHour);
    final reminder = _reminder(
      vehicle,
      OilReminderKind.time,
      cycle: '${overview.last!.id}:${DateOnly.toIso(date)}',
      body: _texts.timeBody(overview.settings.timeIntervalMonths),
    );
    return at.isAfter(_now())
        ? _reminders.schedule(reminder, at)
        : _reminders.showOnce(reminder);
  }

  OilReminder _reminder(
    Vehicle vehicle,
    OilReminderKind kind, {
    required String cycle,
    required String body,
  }) => OilReminder(
    vehicleId: vehicle.id,
    kind: kind,
    cycle: cycle,
    title: _texts.title('${vehicle.make} ${vehicle.model}'),
    body: body,
    channelName: _texts.channelName,
  );
}

final class SyncOilRemindersParams extends Equatable {
  const SyncOilRemindersParams(this.vehicles, {this.allVehicleIds});

  /// The vehicles to bring up to date.
  final List<Vehicle> vehicles;

  /// Every vehicle the user has, when known: reminders of others (deleted
  /// vehicles, or everything after sign-out) are cancelled.
  final Set<String>? allVehicleIds;

  @override
  List<Object?> get props => [vehicles, allVehicleIds];
}
