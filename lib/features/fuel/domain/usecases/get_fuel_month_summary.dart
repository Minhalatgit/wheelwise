import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/fuel_month_summary.dart';
import '../repositories/fuel_repository.dart';
import 'calculate_fuel_average.dart';

/// A month's entries, litres, spend and average for one vehicle.
class GetFuelMonthSummary
    implements UseCase<FuelMonthSummary, GetFuelMonthSummaryParams> {
  const GetFuelMonthSummary(this._repository, this._calculateFuelAverage);

  final FuelRepository _repository;
  final CalculateFuelAverage _calculateFuelAverage;

  @override
  Future<Result<FuelMonthSummary>> call(
    GetFuelMonthSummaryParams params,
  ) async {
    final month = DateTime(params.month.year, params.month.month);
    // Earlier months are needed for the average's starting full tank.
    final result = await _repository.getEntries(
      params.vehicleId,
      before: DateTime(month.year, month.month + 1),
    );
    switch (result) {
      case Err(:final failure):
        return Err(failure);
      case Success(data: final all):
        final entries = [
          for (final e in all)
            if (!e.date.isBefore(month)) e,
        ];
        final average = await _calculateFuelAverage(
          CalculateFuelAverageParams(entries: all, month: month),
        );
        return switch (average) {
          Err(:final failure) => Err(failure),
          Success(:final data) => Success(
            FuelMonthSummary(
              month: month,
              entries: entries,
              totalLitres: entries.fold(0, (sum, e) => sum + e.litres),
              totalSpent: entries.fold(0, (sum, e) => sum + e.totalAmount),
              averageKmPerLitre: data,
            ),
          ),
        };
    }
  }
}

final class GetFuelMonthSummaryParams extends Equatable {
  const GetFuelMonthSummaryParams({
    required this.vehicleId,
    required this.month,
  });

  final String vehicleId;
  final DateTime month;

  @override
  List<Object?> get props => [vehicleId, month];
}
