import '../../../../core/result/result.dart';
import '../entities/vehicle_catalog.dart';

abstract interface class VehicleCatalogRepository {
  /// The makes and models offered on the vehicle form.
  Future<Result<VehicleCatalog>> getCatalog();
}
