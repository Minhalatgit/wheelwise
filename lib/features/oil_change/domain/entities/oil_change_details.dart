import 'package:equatable/equatable.dart';

import '../../../../core/utils/date_format.dart';

/// What the "Log an oil change" form sends.
final class OilChangeDetails extends Equatable {
  const OilChangeDetails({
    required this.vehicleId,
    required this.date,
    required this.odometerKm,
    required this.cost,
    this.oilDescription,
  });

  static const maxOdometerKm = 9999999;
  static const maxCost = 9999999999.99;
  static const descriptionMaxLength = 80;

  final String vehicleId;
  final DateTime date;
  final int odometerKm;

  /// 0 when it was free; no expense is created then.
  final double cost;
  final String? oilDescription;

  /// Date without time, cost with two decimals, blank description as `null`.
  OilChangeDetails normalized() {
    final description = oilDescription?.trim();
    return OilChangeDetails(
      vehicleId: vehicleId,
      date: DateOnly.of(date),
      odometerKm: odometerKm,
      cost: (cost * 100).roundToDouble() / 100,
      oilDescription: description == null || description.isEmpty
          ? null
          : description,
    );
  }

  bool isValid({required DateTime today}) =>
      !date.isAfter(DateOnly.of(today)) &&
      date.year >= 2000 &&
      odometerKm >= 0 &&
      odometerKm <= maxOdometerKm &&
      cost >= 0 &&
      cost <= maxCost &&
      (oilDescription?.runes.length ?? 0) <= descriptionMaxLength;

  @override
  List<Object?> get props => [
    vehicleId,
    date,
    odometerKm,
    cost,
    oilDescription,
  ];
}
