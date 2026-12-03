import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/fuel_entry.dart';
import '../../domain/entities/fuel_entry_details.dart';
import '../../domain/repositories/fuel_repository.dart';
import '../datasources/fuel_remote_data_source.dart';
import '../models/fuel_entry_details_model.dart';

final class FuelRepositoryImpl implements FuelRepository {
  const FuelRepositoryImpl(this._remote);

  final FuelRemoteDataSource _remote;

  @override
  Future<Result<List<FuelEntry>>> getEntries(
    String vehicleId, {
    required DateTime before,
  }) => guardResult(() async {
    final models = await _remote.getEntries(vehicleId, before: before);
    return [for (final m in models) m.toEntity()];
  });

  @override
  Future<Result<FuelEntry>> getEntry(String id) =>
      guardResult(() async => (await _remote.getEntry(id)).toEntity());

  @override
  Future<Result<FuelEntry>> addEntry(
    String vehicleId,
    FuelEntryDetails details,
  ) => guardResult(
    () async => (await _remote.addEntry(
      FuelEntryDetailsModel.fromEntity(vehicleId, details),
    )).toEntity(),
  );

  @override
  Future<Result<FuelEntry>> updateEntry(
    String id,
    String vehicleId,
    FuelEntryDetails details,
  ) => guardResult(
    () async => (await _remote.updateEntry(
      id,
      FuelEntryDetailsModel.fromEntity(vehicleId, details),
    )).toEntity(),
  );

  @override
  Future<Result<void>> deleteEntry(String id) =>
      guardResult(() => _remote.deleteEntry(id));
}
