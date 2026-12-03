import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/geo_point.dart';
import '../entities/trip.dart';
import '../entities/trip_accumulator.dart';
import '../entities/trip_session.dart';
import '../repositories/place_name_repository.dart';
import '../repositories/trip_recorder_repository.dart';
import '../repositories/trip_repository.dart';

/// Ends the buffered trip and saves it. The buffer is deleted only after a
/// successful save, so nothing is lost without a connection. The vehicle's
/// odometer is not changed.
class EndTrip implements UseCase<Trip, NoParams> {
  const EndTrip(
    this._recorder,
    this._trips,
    this._placeNames, {
    this._clock = DateTime.now,
  });

  /// Shorter recordings aren't worth keeping.
  static const double minDistanceM = 100;
  static const int maxLabelLength = 120;

  final TripRecorderRepository _recorder;
  final TripRepository _trips;
  final PlaceNameRepository _placeNames;
  final DateTime Function() _clock;

  @override
  Future<Result<Trip>> call(NoParams params) async {
    var session = await _read();
    if (session case Err(:final failure)) return Err(failure);
    var current = (session as Success<TripSession?>).data;
    if (current == null) {
      return const Err(NotFoundFailure('No trip to end'));
    }

    // Checked before stopping, so a too-short trip keeps recording.
    if (TripAccumulator(current.points).distanceM < minDistanceM) {
      return const Err(ValidationFailure(ValidationReason.tripTooShort));
    }

    if (current.endedAt == null) {
      // A trip that stopped by itself ends at its last reading.
      final endedAt = current.isRecording
          ? _clock().toUtc()
          : current.points.last.time;
      if (await _recorder.stop() case Err(:final failure)) return Err(failure);
      if (await _recorder.markEnded(endedAt) case Err(:final failure)) {
        return Err(failure);
      }
      // Points written while stopping are included.
      session = await _read();
      if (session case Err(:final failure)) return Err(failure);
      current = (session as Success<TripSession?>).data;
      if (current == null) {
        return const Err(NotFoundFailure('No trip to end'));
      }
    }

    final accumulator = TripAccumulator(current.points);
    final endedAt = current.endedAt ?? _clock().toUtc();
    final duration = endedAt.difference(current.startedAt);
    final route = accumulator.route;
    final trip = Trip(
      id: current.id,
      vehicleId: current.vehicleId,
      startedAt: current.startedAt,
      endedAt: duration.isNegative ? current.startedAt : endedAt,
      distanceM: accumulator.distanceM.round(),
      duration: duration.isNegative ? Duration.zero : duration,
      route: route,
      startLabel: await _label(route.first),
      endLabel: await _label(route.last),
    );

    if (await _trips.saveTrip(trip) case Err(:final failure)) {
      return Err(failure);
    }
    // The trip is saved; a leftover buffer is harmless (saving again does
    // nothing), so a failure here isn't reported.
    await _recorder.clear();
    return Success(trip);
  }

  Future<Result<TripSession?>> _read() => _recorder.getSession();

  /// Place names are a nicety: without them the trip is saved anyway.
  Future<String?> _label(GeoPoint point) async =>
      switch (await _placeNames.getPlaceName(point)) {
        Success(:final data?) => String.fromCharCodes(
          data.runes.take(maxLabelLength),
        ),
        _ => null,
      };
}
