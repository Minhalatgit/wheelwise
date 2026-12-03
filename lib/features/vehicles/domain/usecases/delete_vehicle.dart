import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/vehicle_repository.dart';

/// Deletes a vehicle with its fuel entries, expenses, oil changes and trips
/// (database cascade). If it was the default, the database makes the most
/// recently added remaining vehicle the default.
class DeleteVehicle implements UseCase<void, DeleteVehicleParams> {
  const DeleteVehicle(this._repository);

  final VehicleRepository _repository;

  @override
  Future<Result<void>> call(DeleteVehicleParams params) =>
      _repository.deleteVehicle(params.id);
}

final class DeleteVehicleParams extends Equatable {
  const DeleteVehicleParams(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}
