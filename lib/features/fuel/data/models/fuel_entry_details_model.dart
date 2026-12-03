import '../../../../core/utils/date_format.dart';
import '../../domain/entities/fuel_entry_details.dart';

/// The columns the app writes when adding or editing a fuel entry. `id`,
/// `user_id` and the timestamps are database defaults.
final class FuelEntryDetailsModel {
  const FuelEntryDetailsModel({
    required this.vehicleId,
    required this.date,
    required this.odometerKm,
    required this.litres,
    required this.pricePerLitre,
    required this.totalAmount,
    required this.isFullTank,
    this.station,
  });

  factory FuelEntryDetailsModel.fromEntity(
    String vehicleId,
    FuelEntryDetails details,
  ) => FuelEntryDetailsModel(
    vehicleId: vehicleId,
    date: details.date,
    odometerKm: details.odometerKm,
    litres: details.litres,
    pricePerLitre: details.pricePerLitre,
    totalAmount: details.totalAmount,
    isFullTank: details.isFullTank,
    station: details.station,
  );

  factory FuelEntryDetailsModel.fromJson(Map<String, dynamic> json) =>
      FuelEntryDetailsModel(
        vehicleId: json['vehicle_id'] as String,
        date: DateOnly.parse(json['date'] as String),
        odometerKm: (json['odometer_km'] as num).toInt(),
        litres: (json['litres'] as num).toDouble(),
        pricePerLitre: (json['price_per_litre'] as num).toDouble(),
        totalAmount: (json['total_amount'] as num).toDouble(),
        isFullTank: json['is_full_tank'] as bool,
        station: json['station'] as String?,
      );

  final String vehicleId;
  final DateTime date;
  final int odometerKm;
  final double litres;
  final double pricePerLitre;
  final double totalAmount;
  final bool isFullTank;
  final String? station;

  Map<String, dynamic> toJson() => {
    'vehicle_id': vehicleId,
    'date': DateOnly.toIso(date),
    'odometer_km': odometerKm,
    'litres': litres,
    'price_per_litre': pricePerLitre,
    'total_amount': totalAmount,
    'is_full_tank': isFullTank,
    'station': station,
  };

  FuelEntryDetails toEntity() => FuelEntryDetails(
    date: date,
    odometerKm: odometerKm,
    litres: litres,
    pricePerLitre: pricePerLitre,
    isFullTank: isFullTank,
    station: station,
  );
}
