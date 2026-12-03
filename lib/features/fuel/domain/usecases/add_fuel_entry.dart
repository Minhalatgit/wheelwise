import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../vehicles/domain/repositories/vehicle_repository.dart';
import '../entities/fuel_entry.dart';
import '../entities/fuel_entry_details.dart';
import '../repositories/fuel_repository.dart';
import 'check_odometer.dart';

/// Adds a fuel entry.
///
/// Values outside [FuelEntryDetails]' limits fail with
/// [ValidationReason.invalidInput]. The odometer can't be lower than an
/// earlier day's fill-up; an entry dated today (or later) also can't be lower
/// than the vehicle's odometer. Older entries may be, so history can be
/// filled in.
class AddFuelEntry implements UseCase<FuelEntry, AddFuelEntryParams> {
  const AddFuelEntry(
    this._repository,
    this._vehicleRepository, {
    this._clock = DateTime.now,
  });

  final FuelRepository _repository;
  final VehicleRepository _vehicleRepository;
  final DateTime Function() _clock;

  @override
  Future<Result<FuelEntry>> call(AddFuelEntryParams params) async {
    final details = params.details.trimmed();
    if (!details.isValid) {
      return const Err(ValidationFailure(ValidationReason.invalidInput));
    }

    var atLeast = 0;
    final now = _clock();
    if (!details.date.isBefore(DateTime(now.year, now.month, now.day))) {
      switch (await _vehicleRepository.getVehicle(params.vehicleId)) {
        case Err(:final failure):
          return Err(failure);
        case Success(:final data):
          atLeast = data.odometerKm;
      }
    }

    final failure = await checkOdometer(
      _repository,
      vehicleId: params.vehicleId,
      date: details.date,
      odometerKm: details.odometerKm,
      atLeast: atLeast,
    );
    if (failure != null) return Err(failure);
    return _repository.addEntry(params.vehicleId, details);
  }
}

final class AddFuelEntryParams extends Equatable {
  const AddFuelEntryParams({required this.vehicleId, required this.details});

  final String vehicleId;
  final FuelEntryDetails details;

  @override
  List<Object?> get props => [vehicleId, details];
}
