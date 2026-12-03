import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/trip_recorder_repository.dart';

/// Stops recording but keeps the buffered trip (used on sign-out).
class StopTripRecording implements UseCase<void, NoParams> {
  const StopTripRecording(this._repository);

  final TripRecorderRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.stop();
}
