import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/trip.dart';
import '../../domain/repositories/trip_repository.dart';
import '../datasources/trip_remote_data_source.dart';
import '../models/trip_model.dart';

final class TripRepositoryImpl implements TripRepository {
  const TripRepositoryImpl(this._remote);

  final TripRemoteDataSource _remote;

  @override
  Future<Result<List<Trip>>> getTrips(String vehicleId, {DateTime? since}) =>
      guardResult(() async {
        final models = await _remote.getTrips(vehicleId, since: since);
        return models.map((m) => m.toEntity()).toList();
      });

  @override
  Future<Result<Trip>> getTrip(String id) =>
      guardResult(() async => (await _remote.getTrip(id)).toEntity());

  @override
  Future<Result<void>> saveTrip(Trip trip) =>
      guardResult(() => _remote.saveTrip(TripModel.fromEntity(trip)));

  @override
  Future<Result<void>> deleteTrip(String id) =>
      guardResult(() => _remote.deleteTrip(id));
}
