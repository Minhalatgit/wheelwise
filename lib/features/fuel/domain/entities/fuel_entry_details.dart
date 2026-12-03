import 'package:equatable/equatable.dart';

/// What the fuel form sends, for both adding and editing an entry.
final class FuelEntryDetails extends Equatable {
  const FuelEntryDetails({
    required this.date,
    required this.odometerKm,
    required this.litres,
    required this.pricePerLitre,
    required this.isFullTank,
    this.station,
  });

  static const int maxOdometerKm = 9999999;
  static const double maxLitres = 1000;
  static const double maxPricePerLitre = 100000;
  static const int stationMaxLength = 80;

  /// The smallest amount the database's two decimals can hold.
  static const double _minAmount = 0.01;

  final DateTime date;
  final int odometerKm;
  final double litres;
  final double pricePerLitre;
  final bool isFullTank;
  final String? station;

  /// Litres times price, rounded to two decimals.
  double get totalAmount => totalFor(litres, pricePerLitre);

  static double totalFor(double litres, double pricePerLitre) =>
      (litres * pricePerLitre * 100).round() / 100;

  /// Date without a time, station without surrounding spaces (`null` when
  /// empty).
  FuelEntryDetails trimmed() {
    final name = station?.trim() ?? '';
    return FuelEntryDetails(
      date: DateTime(date.year, date.month, date.day),
      odometerKm: odometerKm,
      litres: litres,
      pricePerLitre: pricePerLitre,
      isFullTank: isFullTank,
      station: name.isEmpty ? null : name,
    );
  }

  static bool isValidLitres(double value) =>
      value >= _minAmount && value <= maxLitres;

  static bool isValidPrice(double value) =>
      value >= _minAmount && value <= maxPricePerLitre;

  bool get isValid =>
      odometerKm >= 0 &&
      odometerKm <= maxOdometerKm &&
      isValidLitres(litres) &&
      isValidPrice(pricePerLitre) &&
      (station?.runes.length ?? 0) <= stationMaxLength;

  @override
  List<Object?> get props => [
    date,
    odometerKm,
    litres,
    pricePerLitre,
    isFullTank,
    station,
  ];
}
