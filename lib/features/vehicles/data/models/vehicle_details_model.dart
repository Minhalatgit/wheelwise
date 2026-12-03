import '../../domain/entities/fuel_type.dart';
import '../../domain/entities/vehicle_details.dart';
import '../../domain/entities/vehicle_type.dart';
import 'fuel_type_model.dart';
import 'vehicle_type_model.dart';

/// The insert / update payload for `vehicles`. Never sends `id`, `user_id`
/// or `created_at` (column defaults), and sends `is_default` only as `true`:
/// the database triggers clear the other vehicles' flag and make the first
/// vehicle the default.
final class VehicleDetailsModel {
  const VehicleDetailsModel({
    required this.type,
    required this.make,
    required this.model,
    required this.year,
    required this.registrationNo,
    required this.fuelType,
    required this.odometerKm,
    required this.oilIntervalKm,
    required this.makeDefault,
  });

  factory VehicleDetailsModel.fromEntity(VehicleDetails details) =>
      VehicleDetailsModel(
        type: details.type,
        make: details.make,
        model: details.model,
        year: details.year,
        registrationNo: details.registrationNo,
        fuelType: details.fuelType,
        odometerKm: details.odometerKm,
        oilIntervalKm: details.oilIntervalKm,
        makeDefault: details.makeDefault,
      );

  factory VehicleDetailsModel.fromJson(Map<String, dynamic> json) =>
      VehicleDetailsModel(
        type: VehicleTypeModel.fromJson(json['type'] as String),
        make: json['make'] as String,
        model: json['model'] as String,
        year: (json['year'] as num).toInt(),
        registrationNo: json['registration_no'] as String,
        fuelType: FuelTypeModel.fromJson(json['fuel_type'] as String),
        odometerKm: (json['odometer_km'] as num).toInt(),
        oilIntervalKm: (json['oil_interval_km'] as num).toInt(),
        makeDefault: json['is_default'] as bool? ?? false,
      );

  final VehicleType type;
  final String make;
  final String model;
  final int year;
  final String registrationNo;
  final FuelType fuelType;
  final int odometerKm;
  final int oilIntervalKm;
  final bool makeDefault;

  Map<String, dynamic> toJson() => {
    'type': VehicleTypeModel.toJson(type),
    'make': make,
    'model': model,
    'year': year,
    'registration_no': registrationNo,
    'fuel_type': FuelTypeModel.toJson(fuelType),
    'odometer_km': odometerKm,
    'oil_interval_km': oilIntervalKm,
    if (makeDefault) 'is_default': true,
  };

  VehicleDetails toEntity() => VehicleDetails(
    type: type,
    make: make,
    model: model,
    year: year,
    registrationNo: registrationNo,
    fuelType: fuelType,
    odometerKm: odometerKm,
    oilIntervalKm: oilIntervalKm,
    makeDefault: makeDefault,
  );
}
