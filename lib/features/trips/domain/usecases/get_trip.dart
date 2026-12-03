import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/trip.dart';
import '../repositories/trip_repository.dart';

/// One trip with its route; the parameter is its id.
class GetTrip implements UseCase<Trip, String> {
  const GetTrip(this._repository);

  final TripRepository _repository;

  @override
  Future<Result<Trip>> call(String params) => _repository.getTrip(params);
}
