import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/vehicle.dart';
import '../repositories/vehicle_repository.dart';

/// One vehicle by id, e.g. to fill the edit form.
class GetVehicle implements UseCase<Vehicle, GetVehicleParams> {
  const GetVehicle(this._repository);

  final VehicleRepository _repository;

  @override
  Future<Result<Vehicle>> call(GetVehicleParams params) =>
      _repository.getVehicle(params.id);
}

final class GetVehicleParams extends Equatable {
  const GetVehicleParams(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}
