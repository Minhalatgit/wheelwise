import '../../domain/entities/fuel_type.dart';

/// Maps [FuelType] to the `vehicles.fuel_type` check values.
abstract final class FuelTypeModel {
  static String toJson(FuelType type) => switch (type) {
    FuelType.petrol => 'petrol',
    FuelType.diesel => 'diesel',
    FuelType.cng => 'cng',
    FuelType.hybrid => 'hybrid',
  };

  /// Throws a [FormatException] for a value the app doesn't know.
  static FuelType fromJson(String value) => switch (value) {
    'petrol' => FuelType.petrol,
    'diesel' => FuelType.diesel,
    'cng' => FuelType.cng,
    'hybrid' => FuelType.hybrid,
    _ => throw FormatException('Unknown fuel type', value),
  };
}
