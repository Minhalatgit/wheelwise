import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/fuel_entry.dart';

/// Fuel economy in km/L for a month, from consecutive full-tank entries.
///
/// Between one full tank and the next, the fuel used is everything filled
/// after the first up to and including the second (partial fills too). A
/// stretch counts for the month of the full tank that ends it, so its start
/// may be in an earlier month. The month's value is the total distance of its
/// stretches divided by their total litres; `null` when there is none.
class CalculateFuelAverage
    implements UseCase<double?, CalculateFuelAverageParams> {
  const CalculateFuelAverage();

  @override
  Future<Result<double?>> call(CalculateFuelAverageParams params) async {
    // Odometer order is driving order, even for several fills on one day.
    final entries = [...params.entries]
      ..sort((a, b) {
        final byOdometer = a.odometerKm.compareTo(b.odometerKm);
        return byOdometer != 0 ? byOdometer : a.date.compareTo(b.date);
      });

    var distance = 0;
    var litres = 0.0;
    int? lastFullOdometer;
    var litresSinceFull = 0.0;
    for (final entry in entries) {
      litresSinceFull += entry.litres;
      if (!entry.isFullTank) continue;
      final start = lastFullOdometer;
      if (start != null &&
          entry.odometerKm > start &&
          entry.date.year == params.month.year &&
          entry.date.month == params.month.month) {
        distance += entry.odometerKm - start;
        litres += litresSinceFull;
      }
      lastFullOdometer = entry.odometerKm;
      litresSinceFull = 0;
    }
    return Success(litres > 0 ? distance / litres : null);
  }
}

final class CalculateFuelAverageParams extends Equatable {
  const CalculateFuelAverageParams({
    required this.entries,
    required this.month,
  });

  /// One vehicle's entries, including those before [month]. Any order.
  final List<FuelEntry> entries;
  final DateTime month;

  @override
  List<Object?> get props => [entries, month];
}
