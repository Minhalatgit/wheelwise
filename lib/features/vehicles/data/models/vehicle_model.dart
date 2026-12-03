import '../../domain/entities/fuel_type.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/entities/vehicle_type.dart';
import 'fuel_type_model.dart';
import 'vehicle_type_model.dart';

/// A row of the `vehicles` table. The oil reminder columns are not read
/// here; the oil change feature owns them.
final class VehicleModel {
  const VehicleModel({
    required this.id,
    required this.type,
    required this.make,
    required this.model,
    required this.year,
    required this.registrationNo,
    required this.fuelType,
    required this.odometerKm,
    required this.oilIntervalKm,
    required this.isDefault,
    required this.createdAt,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) => VehicleModel(
    id: json['id'] as String,
    type: VehicleTypeModel.fromJson(json['type'] as String),
    make: json['make'] as String,
    model: json['model'] as String,
    year: (json['year'] as num).toInt(),
    registrationNo: json['registration_no'] as String,
    fuelType: FuelTypeModel.fromJson(json['fuel_type'] as String),
    odometerKm: (json['odometer_km'] as num).toInt(),
    oilIntervalKm: (json['oil_interval_km'] as num).toInt(),
    isDefault: json['is_default'] as bool,
    createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
  );

  final String id;
  final VehicleType type;
  final String make;
  final String model;
  final int year;
  final String registrationNo;
  final FuelType fuelType;
  final int odometerKm;
  final int oilIntervalKm;
  final bool isDefault;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': VehicleTypeModel.toJson(type),
    'make': make,
    'model': model,
    'year': year,
    'registration_no': registrationNo,
    'fuel_type': FuelTypeModel.toJson(fuelType),
    'odometer_km': odometerKm,
    'oil_interval_km': oilIntervalKm,
    'is_default': isDefault,
    'created_at': createdAt.toUtc().toIso8601String(),
  };

  Vehicle toEntity() => Vehicle(
    id: id,
    type: type,
    make: make,
    model: model,
    year: year,
    registrationNo: registrationNo,
    fuelType: fuelType,
    odometerKm: odometerKm,
    oilIntervalKm: oilIntervalKm,
    isDefault: isDefault,
    createdAt: createdAt,
  );
}
