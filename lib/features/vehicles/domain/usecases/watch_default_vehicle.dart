import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/vehicle.dart';
import '../repositories/vehicle_repository.dart';

/// The default vehicle (`null` when the user has no vehicles), kept up to
/// date through Realtime, e.g. when a fuel entry raises its odometer.
///
/// A list with vehicles but none marked default (only possible in the middle
/// of a change: the old default cleared, the new one not yet set) is
/// skipped, so listeners never see a false "no vehicle". Repeated equal
/// values are skipped too.
class WatchDefaultVehicle implements StreamUseCase<Result<Vehicle?>, NoParams> {
  const WatchDefaultVehicle(this._repository);

  final VehicleRepository _repository;

  @override
  Stream<Result<Vehicle?>> call(NoParams params) => _repository
      .watchVehicles()
      .where(
        (result) => switch (result) {
          Success(:final data) => data.isEmpty || data.any((v) => v.isDefault),
          Err() => true,
        },
      )
      .map<Result<Vehicle?>>(
        (result) => switch (result) {
          Success(:final data) => Success(
            data.where((v) => v.isDefault).firstOrNull,
          ),
          Err(:final failure) => Err(failure),
        },
      )
      .distinct(_sameResult);

  static bool _sameResult(Result<Vehicle?> a, Result<Vehicle?> b) =>
      switch ((a, b)) {
        (Success(data: final x), Success(data: final y)) => x == y,
        (Err(failure: final x), Err(failure: final y)) => x == y,
        _ => false,
      };
}
