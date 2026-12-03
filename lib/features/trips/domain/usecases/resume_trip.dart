import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/trip_recorder_repository.dart';

/// Continues a trip whose recording stopped.
class ResumeTrip implements UseCase<void, NoParams> {
  const ResumeTrip(this._repository);

  final TripRecorderRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.resume();
}
