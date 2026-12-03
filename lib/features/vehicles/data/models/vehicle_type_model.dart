import '../../domain/entities/vehicle_type.dart';

/// Maps [VehicleType] to the `vehicles.type` check values.
abstract final class VehicleTypeModel {
  static String toJson(VehicleType type) => switch (type) {
    VehicleType.car => 'car',
    VehicleType.bike => 'bike',
  };

  /// Throws a [FormatException] for a value the app doesn't know.
  static VehicleType fromJson(String value) => switch (value) {
    'car' => VehicleType.car,
    'bike' => VehicleType.bike,
    _ => throw FormatException('Unknown vehicle type', value),
  };
}
