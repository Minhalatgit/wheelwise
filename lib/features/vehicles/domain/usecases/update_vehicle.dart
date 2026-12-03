import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/vehicle.dart';
import '../entities/vehicle_details.dart';
import '../repositories/vehicle_repository.dart';

/// Saves changes to a vehicle. Same trimming and limits as [AddVehicle]'s.
///
/// Leaving "Use as default vehicle" off never clears the default: a user
/// changes it by choosing another vehicle.
class UpdateVehicle implements UseCase<Vehicle, UpdateVehicleParams> {
  const UpdateVehicle(this._repository);

  final VehicleRepository _repository;

  @override
  Future<Result<Vehicle>> call(UpdateVehicleParams params) async {
    final details = params.details.trimmed();
    if (!details.isValid) {
      return const Err(ValidationFailure(ValidationReason.invalidInput));
    }
    return _repository.updateVehicle(params.id, details);
  }
}

final class UpdateVehicleParams extends Equatable {
  const UpdateVehicleParams({required this.id, required this.details});

  final String id;
  final VehicleDetails details;

  @override
  List<Object?> get props => [id, details];
}
