import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/fuel_entry.dart';
import '../entities/fuel_entry_details.dart';
import '../repositories/fuel_repository.dart';
import 'check_odometer.dart';

/// Saves changes to a fuel entry.
///
/// The odometer is checked against earlier days' fill-ups only when the
/// reading or the date changed, so other fields of an old entry can always be
/// corrected. The vehicle's odometer is not compared: it already includes
/// this entry.
class UpdateFuelEntry implements UseCase<FuelEntry, UpdateFuelEntryParams> {
  const UpdateFuelEntry(this._repository);

  final FuelRepository _repository;

  @override
  Future<Result<FuelEntry>> call(UpdateFuelEntryParams params) async {
    final original = params.original;
    final details = params.details.trimmed();
    if (!details.isValid) {
      return const Err(ValidationFailure(ValidationReason.invalidInput));
    }

    if (details.odometerKm != original.odometerKm ||
        details.date != original.date) {
      final failure = await checkOdometer(
        _repository,
        vehicleId: original.vehicleId,
        date: details.date,
        odometerKm: details.odometerKm,
        excludingEntryId: original.id,
      );
      if (failure != null) return Err(failure);
    }
    return _repository.updateEntry(original.id, original.vehicleId, details);
  }
}

final class UpdateFuelEntryParams extends Equatable {
  const UpdateFuelEntryParams({required this.original, required this.details});

  /// The entry as it was loaded.
  final FuelEntry original;
  final FuelEntryDetails details;

  @override
  List<Object?> get props => [original, details];
}
