import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/usecases/watch_default_vehicle.dart';
import '../../domain/entities/fuel_month_summary.dart';
import '../../domain/usecases/get_fuel_month_summary.dart';

part 'fuel_log_event.dart';
part 'fuel_log_state.dart';

/// The Fuel log of the default vehicle, one month at a time. It reloads when
/// the default vehicle changes (including its odometer).
class FuelLogBloc extends Bloc<FuelLogEvent, FuelLogState> {
  FuelLogBloc({
    required this._watchDefaultVehicle,
    required this._getFuelMonthSummary,
    DateTime Function() clock = DateTime.now,
  }) : super(FuelLogInitial(_monthOf(clock()))) {
    // One restartable handler, so a new month or a refresh replaces the
    // running subscription.
    on<FuelLogEvent>(_onEvent, transformer: restartable());
  }

  final WatchDefaultVehicle _watchDefaultVehicle;
  final GetFuelMonthSummary _getFuelMonthSummary;

  /// The month asked for; set before the first await, so a later refresh
  /// uses it even if the state hasn't caught up.
  late DateTime _month = state.month;

  static DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);

  Future<void> _onEvent(FuelLogEvent event, Emitter<FuelLogState> emit) {
    if (event case FuelLogMonthChanged(:final month)) {
      _month = _monthOf(month);
    }
    final month = _month;
    // A refresh keeps what is on screen, unless it belongs to another month.
    final keepsContent =
        event is FuelLogRefreshed &&
        state.month == month &&
        (state is FuelLogLoaded || state is FuelLogNoVehicle);
    if (!keepsContent) emit(FuelLogLoadInProgress(month));

    return emit.forEach(
      _watchDefaultVehicle(const NoParams()).asyncMap(_load(month)),
      onData: (next) => next(state),
    );
  }

  /// Loads [month] for each default vehicle value, as a function of the
  /// state at the time the result is emitted.
  Future<FuelLogState Function(FuelLogState)> Function(Result<Vehicle?>) _load(
    DateTime month,
  ) => (result) async {
    switch (result) {
      case Err(:final failure):
        return (current) => _failed(current, month, failure);
      case Success(data: null):
        return (_) => FuelLogNoVehicle(month);
      case Success(data: final Vehicle vehicle):
        final summary = await _getFuelMonthSummary(
          GetFuelMonthSummaryParams(vehicleId: vehicle.id, month: month),
        );
        return (current) => switch (summary) {
          Success(:final data) => FuelLogLoadSuccess(
            vehicle: vehicle,
            summary: data,
          ),
          // Never keep another vehicle's entries on screen.
          Err(:final failure) =>
            current is FuelLogLoaded && current.vehicle.id != vehicle.id
                ? FuelLogLoadFailure(month, failure)
                : _failed(current, month, failure),
        };
    }
  };

  static FuelLogState _failed(
    FuelLogState current,
    DateTime month,
    Failure failure,
  ) => current is FuelLogLoaded && current.month == month
      ? FuelLogRefreshFailure(
          vehicle: current.vehicle,
          summary: current.summary,
          failure: failure,
        )
      : FuelLogLoadFailure(month, failure);
}
