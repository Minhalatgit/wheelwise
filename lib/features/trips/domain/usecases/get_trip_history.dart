import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/date_format.dart';
import '../entities/trip.dart';
import '../entities/trip_history.dart';
import '../repositories/trip_repository.dart';

/// A vehicle's trips grouped by day, with the totals of the current week
/// (Monday to Sunday, device time).
class GetTripHistory implements UseCase<TripHistory, String> {
  const GetTripHistory(this._repository, {this._clock = DateTime.now});

  final TripRepository _repository;
  final DateTime Function() _clock;

  @override
  Future<Result<TripHistory>> call(String vehicleId) async {
    switch (await _repository.getTrips(vehicleId)) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final data):
        final today = DateOnly.of(_clock());
        final monday = DateTime(
          today.year,
          today.month,
          today.day - (today.weekday - DateTime.monday),
        );
        final days = <DateTime, List<Trip>>{};
        var weekTrips = 0;
        var weekDistance = 0;
        var weekDuration = Duration.zero;
        for (final trip in data) {
          final day = DateOnly.of(trip.startedAt.toLocal());
          (days[day] ??= []).add(trip);
          if (!day.isBefore(monday)) {
            weekTrips++;
            weekDistance += trip.distanceM;
            weekDuration += trip.duration;
          }
        }
        return Success(
          TripHistory(
            days: [for (final e in days.entries) TripDay(e.key, e.value)],
            weekTrips: weekTrips,
            weekDistanceM: weekDistance,
            weekDuration: weekDuration,
          ),
        );
    }
  }
}
