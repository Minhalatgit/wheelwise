import '../../../../core/utils/date_format.dart';
import '../../domain/entities/oil_change.dart';

/// A row of the `oil_changes` table.
final class OilChangeModel {
  const OilChangeModel({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.odometerKm,
    required this.cost,
    this.oilDescription,
  });

  factory OilChangeModel.fromJson(Map<String, dynamic> json) => OilChangeModel(
    id: json['id'] as String,
    vehicleId: json['vehicle_id'] as String,
    date: DateOnly.parse(json['date'] as String),
    odometerKm: (json['odometer_km'] as num).toInt(),
    cost: (json['cost'] as num).toDouble(),
    oilDescription: json['oil_description'] as String?,
  );

  final String id;
  final String vehicleId;
  final DateTime date;
  final int odometerKm;
  final double cost;
  final String? oilDescription;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vehicle_id': vehicleId,
    'date': DateOnly.toIso(date),
    'odometer_km': odometerKm,
    'cost': cost,
    'oil_description': oilDescription,
  };

  OilChange toEntity() => OilChange(
    id: id,
    vehicleId: vehicleId,
    date: date,
    odometerKm: odometerKm,
    cost: cost,
    oilDescription: oilDescription,
  );
}
