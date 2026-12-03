import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/vehicle.dart';
import '../repositories/vehicle_repository.dart';

/// The user's vehicles, oldest first, kept up to date through Realtime.
class WatchVehicles implements StreamUseCase<Result<List<Vehicle>>, NoParams> {
  const WatchVehicles(this._repository);

  final VehicleRepository _repository;

  @override
  Stream<Result<List<Vehicle>>> call(NoParams params) =>
      _repository.watchVehicles();
}
