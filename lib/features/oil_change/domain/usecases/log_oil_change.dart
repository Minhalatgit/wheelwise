import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/date_format.dart';
import '../../../vehicles/domain/repositories/vehicle_repository.dart';
import '../entities/oil_change_details.dart';
import '../repositories/oil_change_repository.dart';
import '../repositories/oil_reminder_repository.dart';

/// Logs an oil change. The reading can't be lower than one from an earlier
/// day's oil change; a change dated today also can't be lower than the
/// vehicle's odometer. When a reminder is on, the notification permission is
/// asked for afterwards; the result is `false` if it was refused.
class LogOilChange implements UseCase<bool, LogOilChangeParams> {
  const LogOilChange(
    this._oilChanges,
    this._vehicles,
    this._reminders, {
    this._now = DateTime.now,
  });

  final OilChangeRepository _oilChanges;
  final VehicleRepository _vehicles;
  final OilReminderRepository _reminders;
  final DateTime Function() _now;

  @override
  Future<Result<bool>> call(LogOilChangeParams params) async {
    final details = params.details.normalized();
    final today = DateOnly.of(_now());
    if (!details.isValid(today: today)) {
      return const Err(ValidationFailure(ValidationReason.invalidInput));
    }

    var limit = 0;
    if (details.date == today) {
      switch (await _vehicles.getVehicle(details.vehicleId)) {
        case Err(:final failure):
          return Err(failure);
        case Success(:final data):
          limit = data.odometerKm;
      }
    }
    final bool remindersOn;
    switch (await _oilChanges.getOverview(details.vehicleId)) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final data):
        remindersOn = data.settings.anyEnabled;
        for (final change in data.history) {
          if (change.date.isBefore(details.date) && change.odometerKm > limit) {
            limit = change.odometerKm;
          }
        }
    }
    if (details.odometerKm < limit) {
      return Err(
        ValidationFailure(ValidationReason.odometerBelowPrevious, limit: limit),
      );
    }

    switch (await _oilChanges.logOilChange(details)) {
      case Err(:final failure):
        return Err(failure);
      case Success():
        if (!remindersOn) return const Success(true);
        // The change is saved: a failing permission request isn't an error.
        return Success(switch (await _reminders.requestPermission()) {
          Success(:final data) => data,
          Err() => true,
        });
    }
  }
}

final class LogOilChangeParams extends Equatable {
  const LogOilChangeParams(this.details);

  final OilChangeDetails details;

  @override
  List<Object?> get props => [details];
}
