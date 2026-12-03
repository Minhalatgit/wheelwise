import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/trip_repository.dart';

/// Deletes the trip with the given id.
class DeleteTrip implements UseCase<void, String> {
  const DeleteTrip(this._repository);

  final TripRepository _repository;

  @override
  Future<Result<void>> call(String params) => _repository.deleteTrip(params);
}
