import 'package:equatable/equatable.dart';

/// One fill-up of a vehicle.
final class FuelEntry extends Equatable {
  const FuelEntry({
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

  final String id;
  final String vehicleId;

  /// Day of the fill-up, at local midnight.
  final DateTime date;
  final int odometerKm;
  final double litres;
  final double pricePerLitre;
  final double totalAmount;

  /// Only full-tank fill-ups start and end a fuel average.
  final bool isFullTank;
  final String? station;

  @override
  List<Object?> get props => [
    id,
    vehicleId,
    date,
    odometerKm,
    litres,
    pricePerLitre,
    totalAmount,
    isFullTank,
    station,
  ];
}
