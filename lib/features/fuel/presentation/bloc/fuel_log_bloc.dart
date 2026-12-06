import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/entities/vehicle_selection.dart';
import '../../../vehicles/domain/usecases/watch_vehicle_selection.dart';
import '../../domain/entities/fuel_month_summary.dart';
import '../../domain/usecases/get_fuel_month_summary.dart';

part 'fuel_log_event.dart';
part 'fuel_log_state.dart';

/// The Fuel log of one vehicle, one month at a time: the default vehicle until
/// the user picks another, for as long as the screen is open. It reloads when
/// the vehicle changes (including its odometer).
class FuelLogBloc extends Bloc<FuelLogEvent, FuelLogState> {
  FuelLogBloc({
    required this._watchVehicleSelection,
    required this._getFuelMonthSummary,
    DateTime Function() clock = DateTime.now,
  }) : super(FuelLogInitial(_monthOf(clock()))) {
    // One restartable handler, so a new month or a refresh replaces the
    // running subscription.
    on<FuelLogEvent>(_onEvent, transformer: restartable());
  }

  final WatchVehicleSelection _watchVehicleSelection;
  final GetFuelMonthSummary _getFuelMonthSummary;

  /// The month asked for; set before the first await, so a later refresh
  /// uses it even if the state hasn't caught up.
  late DateTime _month = state.month;

  /// The vehicle picked by the user; `null` follows the default vehicle.
  String? _vehicleId;

  static DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);

  Future<void> _onEvent(FuelLogEvent event, Emitter<FuelLogState> emit) {
    if (event case FuelLogMonthChanged(:final month)) {
      _month = _monthOf(month);
    }
    if (event case FuelLogVehicleSelected(:final vehicleId)) {
      _vehicleId = vehicleId;
    }
    final month = _month;
    // A refresh keeps what is on screen, unless it belongs to another month.
    final keepsContent =
        event is FuelLogRefreshed &&
        state.month == month &&
        (state is FuelLogLoaded || state is FuelLogNoVehicle);
    if (!keepsContent) emit(FuelLogLoadInProgress(month));

    return emit.forEach(
      _watchVehicleSelection(WatchVehicleSelectionParams(vehicleId: _vehicleId))
          .asyncMap(_load(month)),
      onData: (next) => next(state),
    );
  }

  /// Loads [month] for each default vehicle value, as a function of the
  /// state at the time the result is emitted.
  Future<FuelLogState Function(FuelLogState)> Function(Result<VehicleSelection>)
  _load(DateTime month) => (result) async {
    switch (result) {
      case Err(:final failure):
        return (current) => _failed(current, month, failure);
      case Success(data: VehicleSelection(selected: null)):
        return (_) => FuelLogNoVehicle(month);
      case Success(
        data: VehicleSelection(:final Vehicle selected, :final vehicles),
      ):
        final vehicle = selected;
        final summary = await _getFuelMonthSummary(
          GetFuelMonthSummaryParams(vehicleId: vehicle.id, month: month),
        );
        return (current) => switch (summary) {
          Success(:final data) => FuelLogLoadSuccess(
            vehicle: vehicle,
            vehicles: vehicles,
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
          vehicles: current.vehicles,
          summary: current.summary,
          failure: failure,
        )
      : FuelLogLoadFailure(month, failure);
}
