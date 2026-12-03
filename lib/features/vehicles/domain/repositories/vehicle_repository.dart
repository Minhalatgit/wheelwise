import '../../../../core/result/result.dart';
import '../entities/vehicle.dart';
import '../entities/vehicle_details.dart';

abstract interface class VehicleRepository {
  /// The signed-in user's vehicles, oldest first, now and after every change
  /// (Supabase Realtime). A failure is emitted as an [Err] value; the stream
  /// may end after a failure to load.
  Stream<Result<List<Vehicle>>> watchVehicles();

  Future<Result<Vehicle>> getVehicle(String id);

  Future<Result<Vehicle>> addVehicle(VehicleDetails details);

  Future<Result<Vehicle>> updateVehicle(String id, VehicleDetails details);

  Future<Result<void>> deleteVehicle(String id);

  /// Makes [id] the default vehicle; the database clears the others.
  Future<Result<void>> setDefaultVehicle(String id);
}
