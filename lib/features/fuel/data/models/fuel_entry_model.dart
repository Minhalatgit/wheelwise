import '../../../../core/utils/date_format.dart';
import '../../domain/entities/fuel_entry.dart';

/// A row of the `fuel_entries` table.
final class FuelEntryModel {
  const FuelEntryModel({
    required this.id,
    required this.vehicleId,
    required this.date,
    required this.odometerKm,
    required this.litres,
    required this.pricePerLitre,
    required this.totalAmount,
    required this.isFullTank,
    this.station,
  });

  factory FuelEntryModel.fromJson(Map<String, dynamic> json) => FuelEntryModel(
    id: json['id'] as String,
    vehicleId: json['vehicle_id'] as String,
    date: DateOnly.parse(json['date'] as String),
    odometerKm: (json['odometer_km'] as num).toInt(),
    litres: (json['litres'] as num).toDouble(),
    pricePerLitre: (json['price_per_litre'] as num).toDouble(),
    totalAmount: (json['total_amount'] as num).toDouble(),
    isFullTank: json['is_full_tank'] as bool,
    station: json['station'] as String?,
  );

  final String id;
  final String vehicleId;
  final DateTime date;
  final int odometerKm;
  final double litres;
  final double pricePerLitre;
  final double totalAmount;
  final bool isFullTank;
  final String? station;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vehicle_id': vehicleId,
    'date': DateOnly.toIso(date),
    'odometer_km': odometerKm,
    'litres': litres,
    'price_per_litre': pricePerLitre,
    'total_amount': totalAmount,
    'is_full_tank': isFullTank,
    'station': station,
  };

  FuelEntry toEntity() => FuelEntry(
    id: id,
    vehicleId: vehicleId,
    date: date,
    odometerKm: odometerKm,
    litres: litres,
    pricePerLitre: pricePerLitre,
    totalAmount: totalAmount,
    isFullTank: isFullTank,
    station: station,
  );
}
