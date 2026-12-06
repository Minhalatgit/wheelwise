import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/utils/date_format.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/entities/vehicle_selection.dart';
import '../../../vehicles/domain/usecases/watch_vehicle_selection.dart';
import '../../domain/entities/expense_month_summary.dart';
import '../../domain/usecases/get_expense_month.dart';

part 'expenses_event.dart';
part 'expenses_state.dart';

/// The Expenses screen: one month of a vehicle's expenses. The default
/// vehicle until the user picks another, for as long as the screen is open.
class ExpensesBloc extends Bloc<ExpensesEvent, ExpensesState> {
  ExpensesBloc({
    required this._watchVehicleSelection,
    required this._getExpenseMonth,
    DateTime Function() now = DateTime.now,
  }) : super(ExpensesInitial(DateOnly.monthOf(now()))) {
    on<ExpensesSubscriptionEvent>(_onSubscription, transformer: restartable());
    on<ExpensesReloadEvent>(_onReload, transformer: restartable());
  }

  final WatchVehicleSelection _watchVehicleSelection;
  final GetExpenseMonth _getExpenseMonth;

  /// The vehicle picked by the user; `null` follows the default vehicle.
  String? _vehicleId;

  /// The last vehicle received; [_hasVehicleValue] tells "none yet" apart
  /// from "the user has no vehicles".
  Vehicle? _vehicle;
  List<Vehicle> _vehicles = const [];
  bool _hasVehicleValue = false;

  Future<void> _onSubscription(
    ExpensesSubscriptionEvent event,
    Emitter<ExpensesState> emit,
  ) {
    if (event case ExpensesVehicleSelected(:final vehicleId)) {
      _vehicleId = vehicleId;
    }
    if (state is! ExpensesLoaded) emit(ExpensesLoadInProgress(state.month));
    return emit.onEach(
      _watchVehicleSelection(
        WatchVehicleSelectionParams(vehicleId: _vehicleId),
      ),
      onData: (result) => add(_ExpensesVehicleReceived(result)),
    );
  }

  Future<void> _onReload(
    ExpensesReloadEvent event,
    Emitter<ExpensesState> emit,
  ) async {
    var month = state.month;
    switch (event) {
      case ExpensesMonthChanged():
        month = DateOnly.monthOf(event.month);
      case _ExpensesVehicleReceived(:final result):
        switch (result) {
          case Success(:final data):
            _vehicle = data.selected;
            _vehicles = data.vehicles;
            _hasVehicleValue = true;
          case Err(:final failure):
            emit(switch (state) {
              ExpensesLoaded(:final vehicle, :final vehicles, :final summary) =>
                ExpensesRefreshFailure(vehicle, vehicles, summary, failure),
              _ => ExpensesLoadFailure(month, failure),
            });
            return;
        }
      case ExpensesRefreshed():
        break;
    }

    final vehicle = _vehicle;
    if (vehicle == null) {
      emit(
        _hasVehicleValue
            ? ExpensesNoVehicle(month)
            : ExpensesLoadInProgress(month),
      );
      return;
    }

    // Data already shown for this vehicle and month stays while reloading.
    final shown = switch (state) {
      ExpensesLoaded(vehicle: final v, :final summary)
          when v.id == vehicle.id && summary.month == month =>
        summary,
      _ => null,
    };
    if (shown == null) {
      emit(
        ExpensesLoadInProgress(month, vehicle: vehicle, vehicles: _vehicles),
      );
    }

    final result = await _getExpenseMonth(
      GetExpenseMonthParams(vehicleId: vehicle.id, month: month),
    );
    if (emit.isDone) return;
    emit(switch (result) {
      Success(:final data) => ExpensesLoadSuccess(vehicle, _vehicles, data),
      Err(:final failure) =>
        shown == null
            ? ExpensesLoadFailure(
                month,
                failure,
                vehicle: vehicle,
                vehicles: _vehicles,
              )
            : ExpensesRefreshFailure(vehicle, _vehicles, shown, failure),
    });
  }
}
