import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/vehicle_catalog.dart';
import '../../domain/entities/vehicle_type.dart';
import '../../domain/repositories/vehicle_catalog_repository.dart';
import '../datasources/vehicle_catalog_local_data_source.dart';

final class VehicleCatalogRepositoryImpl implements VehicleCatalogRepository {
  const VehicleCatalogRepositoryImpl(this._localDataSource);

  final VehicleCatalogLocalDataSource _localDataSource;

  @override
  Future<Result<VehicleCatalog>> getCatalog() async {
    try {
      final raw = _localDataSource.getCatalog();
      return Success(
        VehicleCatalog({
          for (final type in VehicleType.values) type: ?raw[type.name],
        }),
      );
    } on CacheException catch (e) {
      return Err(CacheFailure(e.message));
    } on Object catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }
}
