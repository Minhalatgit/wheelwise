import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/location_access.dart';
import '../repositories/trip_recorder_repository.dart';

/// Whether trips may read the location, without asking.
class GetLocationAccess implements UseCase<LocationAccess, NoParams> {
  const GetLocationAccess(this._repository);

  final TripRecorderRepository _repository;

  @override
  Future<Result<LocationAccess>> call(NoParams params) =>
      _repository.getLocationAccess();
}
