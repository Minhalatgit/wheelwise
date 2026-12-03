import '../../../../core/result/result.dart';
import '../entities/trip.dart';

abstract interface class TripRepository {
  /// The vehicle's trips that started at or after [since] (all when `null`),
  /// newest first, without their routes.
  Future<Result<List<Trip>>> getTrips(String vehicleId, {DateTime? since});

  /// One trip, with its route.
  Future<Result<Trip>> getTrip(String id);

  /// Saves a recorded trip. Saving the same [Trip.id] again does nothing.
  Future<Result<void>> saveTrip(Trip trip);

  Future<Result<void>> deleteTrip(String id);
}
