import '../../../../core/result/result.dart';
import '../entities/oil_change_details.dart';
import '../entities/oil_change_overview.dart';
import '../entities/oil_reminder_settings.dart';

abstract interface class OilChangeRepository {
  Future<Result<OilChangeOverview>> getOverview(String vehicleId);

  /// Saves the change and, if it cost something, its Service expense.
  Future<Result<void>> logOilChange(OilChangeDetails details);

  /// Deletes the change together with its Service expense.
  Future<Result<void>> deleteOilChange(String id);

  Future<Result<void>> updateReminderSettings(
    String vehicleId,
    OilReminderSettings settings,
  );
}
