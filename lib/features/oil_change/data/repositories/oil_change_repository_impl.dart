import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/oil_change_details.dart';
import '../../domain/entities/oil_change_overview.dart';
import '../../domain/entities/oil_reminder_settings.dart';
import '../../domain/repositories/oil_change_repository.dart';
import '../datasources/oil_change_remote_data_source.dart';
import '../models/oil_change_details_model.dart';
import '../models/oil_reminder_settings_model.dart';

final class OilChangeRepositoryImpl implements OilChangeRepository {
  const OilChangeRepositoryImpl(this._remote);

  final OilChangeRemoteDataSource _remote;

  @override
  Future<Result<OilChangeOverview>> getOverview(String vehicleId) =>
      guardResult(() async {
        final changes = await _remote.getOilChanges(vehicleId);
        final settings = await _remote.getReminderSettings(vehicleId);
        return OilChangeOverview(
          history: [for (final change in changes) change.toEntity()],
          settings: settings.toEntity(),
        );
      });

  @override
  Future<Result<void>> logOilChange(OilChangeDetails details) => guardResult(
    () => _remote.logOilChange(OilChangeDetailsModel.fromEntity(details)),
  );

  @override
  Future<Result<void>> deleteOilChange(String id) =>
      guardResult(() => _remote.deleteOilChange(id));

  @override
  Future<Result<void>> updateReminderSettings(
    String vehicleId,
    OilReminderSettings settings,
  ) => guardResult(
    () => _remote.updateReminderSettings(
      vehicleId,
      OilReminderSettingsModel.fromEntity(settings),
    ),
  );
}
