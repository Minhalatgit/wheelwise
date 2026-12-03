import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../repositories/fuel_repository.dart';

/// The odometer rule shared by adding and editing a fuel entry: a reading
/// can't be lower than one from an earlier day's fill-up, or than [atLeast].
///
/// Returns the failure, or `null` when the reading is acceptable.
Future<Failure?> checkOdometer(
  FuelRepository repository, {
  required String vehicleId,
  required DateTime date,
  required int odometerKm,
  int atLeast = 0,
  String? excludingEntryId,
}) async {
  switch (await repository.getEntries(vehicleId, before: date)) {
    case Err(:final failure):
      return failure;
    case Success(:final data):
      var limit = atLeast;
      for (final entry in data) {
        if (entry.id != excludingEntryId && entry.odometerKm > limit) {
          limit = entry.odometerKm;
        }
      }
      return odometerKm < limit
          ? ValidationFailure(
              ValidationReason.odometerBelowPrevious,
              limit: limit,
            )
          : null;
  }
}
