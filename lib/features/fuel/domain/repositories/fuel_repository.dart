import '../../../../core/result/result.dart';
import '../entities/fuel_entry.dart';
import '../entities/fuel_entry_details.dart';

abstract interface class FuelRepository {
  /// The vehicle's entries dated before [before] (the day itself excluded),
  /// newest first.
  Future<Result<List<FuelEntry>>> getEntries(
    String vehicleId, {
    required DateTime before,
  });

  Future<Result<FuelEntry>> getEntry(String id);

  Future<Result<FuelEntry>> addEntry(
    String vehicleId,
    FuelEntryDetails details,
  );

  Future<Result<FuelEntry>> updateEntry(
    String id,
    String vehicleId,
    FuelEntryDetails details,
  );

  Future<Result<void>> deleteEntry(String id);
}
