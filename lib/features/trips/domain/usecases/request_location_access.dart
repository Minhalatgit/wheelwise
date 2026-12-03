import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/location_access.dart';
import '../repositories/trip_recorder_repository.dart';

/// Asks for "While using the app" location access.
class RequestLocationAccess implements UseCase<LocationAccess, NoParams> {
  const RequestLocationAccess(this._repository);

  final TripRecorderRepository _repository;

  @override
  Future<Result<LocationAccess>> call(NoParams params) =>
      _repository.requestLocationAccess();
}
