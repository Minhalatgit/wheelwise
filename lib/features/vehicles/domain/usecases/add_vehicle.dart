import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/vehicle.dart';
import '../entities/vehicle_details.dart';
import '../repositories/vehicle_repository.dart';

/// Adds a vehicle. Text is trimmed; values outside [VehicleDetails]' limits
/// fail with [ValidationReason.invalidInput] without calling the backend.
class AddVehicle implements UseCase<Vehicle, AddVehicleParams> {
  const AddVehicle(this._repository);

  final VehicleRepository _repository;

  @override
  Future<Result<Vehicle>> call(AddVehicleParams params) async {
    final details = params.details.trimmed();
    if (!details.isValid) {
      return const Err(ValidationFailure(ValidationReason.invalidInput));
    }
    return _repository.addVehicle(details);
  }
}

final class AddVehicleParams extends Equatable {
  const AddVehicleParams(this.details);

  final VehicleDetails details;

  @override
  List<Object?> get props => [details];
}
