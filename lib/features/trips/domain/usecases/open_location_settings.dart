import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/location_access.dart';
import '../repositories/trip_recorder_repository.dart';

/// Opens the settings page that can change the given access.
class OpenLocationSettings implements UseCase<void, LocationAccess> {
  const OpenLocationSettings(this._repository);

  final TripRecorderRepository _repository;

  @override
  Future<Result<void>> call(LocationAccess params) =>
      _repository.openSettings(params);
}
