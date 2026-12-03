import '../../../../core/result/result.dart';
import '../entities/geo_point.dart';

abstract interface class PlaceNameRepository {
  /// A short name for the area around [point] (e.g. "Clifton"), or `null`
  /// when there is none.
  Future<Result<String?>> getPlaceName(GeoPoint point);
}
