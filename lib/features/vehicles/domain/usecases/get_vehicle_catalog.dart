import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/vehicle_catalog.dart';
import '../repositories/vehicle_catalog_repository.dart';

/// The makes and models offered on the vehicle form.
class GetVehicleCatalog implements UseCase<VehicleCatalog, NoParams> {
  const GetVehicleCatalog(this._repository);

  final VehicleCatalogRepository _repository;

  @override
  Future<Result<VehicleCatalog>> call(NoParams params) =>
      _repository.getCatalog();
}
