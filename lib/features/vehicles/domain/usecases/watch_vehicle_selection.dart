import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/vehicle.dart';
import '../entities/vehicle_selection.dart';
import '../repositories/vehicle_repository.dart';

/// The vehicle a screen is about, together with all the user's vehicles, kept
/// up to date through Realtime.
///
/// The selected vehicle is [WatchVehicleSelectionParams.vehicleId], or the
/// default vehicle when none is given or that vehicle no longer exists (e.g.
/// it was deleted). Like [WatchDefaultVehicle], a list with vehicles but none
/// marked default is skipped, and repeated equal values are skipped.
class WatchVehicleSelection
    implements
        StreamUseCase<Result<VehicleSelection>, WatchVehicleSelectionParams> {
  const WatchVehicleSelection(this._repository);

  final VehicleRepository _repository;

  @override
  Stream<Result<VehicleSelection>> call(WatchVehicleSelectionParams params) =>
      _repository
          .watchVehicles()
          .where(
            (result) => switch (result) {
              Success(:final data) =>
                data.isEmpty || data.any((v) => v.isDefault),
              Err() => true,
            },
          )
          .map<Result<VehicleSelection>>(
            (result) => switch (result) {
              Success(:final data) => Success(
                VehicleSelection(
                  selected: _pick(data, params.vehicleId),
                  vehicles: data,
                ),
              ),
              Err(:final failure) => Err(failure),
            },
          )
          .distinct(_sameResult);

  static Vehicle? _pick(List<Vehicle> vehicles, String? id) =>
      vehicles.where((v) => v.id == id).firstOrNull ??
      vehicles.where((v) => v.isDefault).firstOrNull;

  static bool _sameResult(
    Result<VehicleSelection> a,
    Result<VehicleSelection> b,
  ) => switch ((a, b)) {
    (Success(data: final x), Success(data: final y)) => x == y,
    (Err(failure: final x), Err(failure: final y)) => x == y,
    _ => false,
  };
}

final class WatchVehicleSelectionParams extends Equatable {
  const WatchVehicleSelectionParams({this.vehicleId});

  /// The chosen vehicle; `null` selects the default vehicle.
  final String? vehicleId;

  @override
  List<Object?> get props => [vehicleId];
}
