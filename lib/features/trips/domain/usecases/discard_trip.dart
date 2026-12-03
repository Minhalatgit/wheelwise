import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/trip_recorder_repository.dart';

/// Throws the unfinished trip away.
class DiscardTrip implements UseCase<void, NoParams> {
  const DiscardTrip(this._repository);

  final TripRecorderRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.clear();
}
