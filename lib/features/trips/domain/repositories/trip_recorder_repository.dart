import '../../../../core/result/result.dart';
import '../entities/location_access.dart';
import '../entities/trip_session.dart';

/// On-device recording: location permission, background recording and the
/// buffered points.
abstract interface class TripRecorderRepository {
  /// The signed-in user's unfinished trip, or `null`.
  Future<Result<TripSession?>> getSession();

  /// Buffers a new trip and starts recording it.
  Future<Result<void>> start({
    required String vehicleId,
    required String vehicleName,
    required DateTime startedAt,
  });

  /// Continues recording the buffered trip.
  Future<Result<void>> resume();

  /// Stops collecting points and keeps the buffer.
  Future<Result<void>> stop();

  /// Marks the buffered trip as ended, so a retried upload keeps this time.
  Future<Result<void>> markEnded(DateTime endedAt);

  /// Stops recording and deletes the buffer.
  Future<Result<void>> clear();

  Future<Result<LocationAccess>> getLocationAccess();

  Future<Result<LocationAccess>> requestLocationAccess();

  /// The system's location settings for [LocationAccess.serviceOff], else the
  /// app's settings page.
  Future<Result<void>> openSettings(LocationAccess access);

  /// Asks for notification permission; `true` when allowed.
  Future<Result<bool>> requestNotificationPermission();
}
