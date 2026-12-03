import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../vehicles/domain/usecases/watch_default_vehicle.dart';
import '../repositories/trip_recorder_repository.dart';

/// Starts recording a trip for the default vehicle. Location access must
/// already be granted. Notification permission is asked for on the way, but a
/// refusal doesn't stop the trip.
class StartTrip implements UseCase<void, NoParams> {
  const StartTrip(
    this._recorder,
    this._watchDefaultVehicle, {
    this._clock = DateTime.now,
  });

  final TripRecorderRepository _recorder;
  final WatchDefaultVehicle _watchDefaultVehicle;
  final DateTime Function() _clock;

  @override
  Future<Result<void>> call(NoParams params) async {
    switch (await _recorder.getSession()) {
      case Err(:final failure):
        return Err(failure);
      // A trip is already running: keep it.
      case Success(data: != null):
        return const Success(null);
      case Success():
        break;
    }
    switch (await _watchDefaultVehicle(const NoParams()).first) {
      case Err(:final failure):
        return Err(failure);
      case Success(data: null):
        return const Err(ValidationFailure(ValidationReason.noVehicle));
      case Success(data: final vehicle?):
        await _recorder.requestNotificationPermission();
        return _recorder.start(
          vehicleId: vehicle.id,
          vehicleName: '${vehicle.make} ${vehicle.model}',
          startedAt: _clock().toUtc(),
        );
    }
  }
}
