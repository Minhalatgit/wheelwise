import '../../../../core/utils/date_format.dart';
import '../../domain/entities/oil_change_details.dart';

/// The parameters of the `log_oil_change` database function.
final class OilChangeDetailsModel {
  const OilChangeDetailsModel({
    required this.vehicleId,
    required this.date,
    required this.odometerKm,
    required this.cost,
    this.oilDescription,
  });

  factory OilChangeDetailsModel.fromEntity(OilChangeDetails details) =>
      OilChangeDetailsModel(
        vehicleId: details.vehicleId,
        date: details.date,
        odometerKm: details.odometerKm,
        cost: details.cost,
        oilDescription: details.oilDescription,
      );

  factory OilChangeDetailsModel.fromJson(Map<String, dynamic> json) =>
      OilChangeDetailsModel(
        vehicleId: json['p_vehicle_id'] as String,
        date: DateOnly.parse(json['p_date'] as String),
        odometerKm: (json['p_odometer_km'] as num).toInt(),
        cost: (json['p_cost'] as num).toDouble(),
        oilDescription: json['p_oil_description'] as String?,
      );

  final String vehicleId;
  final DateTime date;
  final int odometerKm;
  final double cost;
  final String? oilDescription;

  Map<String, dynamic> toJson() => {
    'p_vehicle_id': vehicleId,
    'p_date': DateOnly.toIso(date),
    'p_odometer_km': odometerKm,
    'p_oil_description': oilDescription,
    'p_cost': cost,
  };

  OilChangeDetails toEntity() => OilChangeDetails(
    vehicleId: vehicleId,
    date: date,
    odometerKm: odometerKm,
    cost: cost,
    oilDescription: oilDescription,
  );
}
