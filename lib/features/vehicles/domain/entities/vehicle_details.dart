import 'package:equatable/equatable.dart';

import 'fuel_type.dart';
import 'vehicle_type.dart';

/// What the user enters on the add / edit vehicle form.
///
/// The limits below match the database checks on `vehicles` (text lengths,
/// year range) plus app-side bounds for the numbers.
final class VehicleDetails extends Equatable {
  const VehicleDetails({
    required this.type,
    required this.make,
    required this.model,
    required this.year,
    required this.registrationNo,
    required this.fuelType,
    required this.odometerKm,
    required this.oilIntervalKm,
    this.makeDefault = false,
  });

  static const int makeMaxLength = 50;
  static const int modelMaxLength = 50;
  static const int registrationMaxLength = 20;
  static const int minYear = 1950;

  /// The database accepts up to 2100; the form also stops at next year.
  static const int maxYear = 2100;
  static const int maxOdometerKm = 9999999;
  static const int minOilIntervalKm = 100;
  static const int maxOilIntervalKm = 50000;

  final VehicleType type;
  final String make;
  final String model;
  final int year;
  final String registrationNo;
  final FuelType fuelType;
  final int odometerKm;
  final int oilIntervalKm;

  /// "Use as default vehicle". Only `true` is ever sent: the database clears
  /// the flag on the user's other vehicles, and makes the first vehicle the
  /// default on its own.
  final bool makeDefault;

  /// The same details with surrounding spaces removed from the text fields.
  VehicleDetails trimmed() => VehicleDetails(
    type: type,
    make: make.trim(),
    model: model.trim(),
    year: year,
    registrationNo: registrationNo.trim(),
    fuelType: fuelType,
    odometerKm: odometerKm,
    oilIntervalKm: oilIntervalKm,
    makeDefault: makeDefault,
  );

  /// Whether every value is within the limits above. Text lengths count
  /// code points, as Postgres `char_length` does.
  bool get isValid =>
      _lengthWithin(make, makeMaxLength) &&
      _lengthWithin(model, modelMaxLength) &&
      _lengthWithin(registrationNo, registrationMaxLength) &&
      year >= minYear &&
      year <= maxYear &&
      odometerKm >= 0 &&
      odometerKm <= maxOdometerKm &&
      oilIntervalKm >= minOilIntervalKm &&
      oilIntervalKm <= maxOilIntervalKm;

  static bool _lengthWithin(String value, int max) {
    final length = value.runes.length;
    return length >= 1 && length <= max;
  }

  @override
  List<Object?> get props => [
    type,
    make,
    model,
    year,
    registrationNo,
    fuelType,
    odometerKm,
    oilIntervalKm,
    makeDefault,
  ];
}
