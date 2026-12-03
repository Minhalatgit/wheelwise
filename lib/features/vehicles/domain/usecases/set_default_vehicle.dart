import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/vehicle_repository.dart';

/// Makes a vehicle the default vehicle. The database clears the flag on the
/// user's other vehicles.
class SetDefaultVehicle implements UseCase<void, SetDefaultVehicleParams> {
  const SetDefaultVehicle(this._repository);

  final VehicleRepository _repository;

  @override
  Future<Result<void>> call(SetDefaultVehicleParams params) =>
      _repository.setDefaultVehicle(params.id);
}

final class SetDefaultVehicleParams extends Equatable {
  const SetDefaultVehicleParams(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}
