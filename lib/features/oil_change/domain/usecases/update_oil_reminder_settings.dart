import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/oil_reminder_settings.dart';
import '../repositories/oil_change_repository.dart';
import '../repositories/oil_reminder_repository.dart';

/// Saves the reminder choices. Turning a reminder on asks for the
/// notification permission; the choice is saved either way (the in-app
/// inbox still works). The result is `false` if permission was refused.
class UpdateOilReminderSettings
    implements UseCase<bool, UpdateOilReminderSettingsParams> {
  const UpdateOilReminderSettings(this._oilChanges, this._reminders);

  final OilChangeRepository _oilChanges;
  final OilReminderRepository _reminders;

  @override
  Future<Result<bool>> call(UpdateOilReminderSettingsParams params) async {
    var allowed = true;
    if (params.turnsOn) {
      if (await _reminders.requestPermission() case Success(:final data)) {
        allowed = data;
      }
    }
    return switch (await _oilChanges.updateReminderSettings(
      params.vehicleId,
      params.settings,
    )) {
      Success() => Success(allowed),
      Err(:final failure) => Err(failure),
    };
  }
}

final class UpdateOilReminderSettingsParams extends Equatable {
  const UpdateOilReminderSettingsParams({
    required this.vehicleId,
    required this.settings,
    required this.turnsOn,
  });

  final String vehicleId;
  final OilReminderSettings settings;

  /// Whether this change switches a reminder on.
  final bool turnsOn;

  @override
  List<Object?> get props => [vehicleId, settings, turnsOn];
}
