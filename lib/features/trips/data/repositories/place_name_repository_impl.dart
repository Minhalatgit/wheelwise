import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/repositories/place_name_repository.dart';
import '../datasources/place_name_data_source.dart';

final class PlaceNameRepositoryImpl implements PlaceNameRepository {
  const PlaceNameRepositoryImpl(this._dataSource);

  final PlaceNameDataSource _dataSource;

  @override
  Future<Result<String?>> getPlaceName(GeoPoint point) => guardResult(
    () async => (await _dataSource.getPlace(
      point.latitude,
      point.longitude,
    ))?.toEntity(),
  );
}
