import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/usecases/get_vehicle.dart';
import '../../../vehicles/domain/entities/vehicle_selection.dart';
import '../../../vehicles/domain/usecases/watch_vehicle_selection.dart';
import '../../domain/entities/oil_change_details.dart';
import '../../domain/usecases/log_oil_change.dart';
import '../../domain/usecases/sync_oil_reminders.dart';

part 'oil_change_log_event.dart';
part 'oil_change_log_state.dart';

/// The "Log an oil change" form. It opens for the default vehicle, which the
/// user can change.
class OilChangeLogBloc extends Bloc<OilChangeLogEvent, OilChangeLogState> {
  OilChangeLogBloc({
    required this._watchVehicleSelection,
    required this._getVehicle,
    required this._logOilChange,
    required this._syncReminders,
  }) : super(const OilChangeLogInitial()) {
    on<OilChangeLogStarted>(_onStarted, transformer: restartable());
    on<OilChangeLogVehicleSelected>(_onVehicleSelected);
    on<OilChangeLogSubmitted>(_onSubmitted, transformer: droppable());
  }

  final WatchVehicleSelection _watchVehicleSelection;
  final GetVehicle _getVehicle;
  final LogOilChange _logOilChange;
  final SyncOilReminders _syncReminders;

  /// The vehicle id the form was opened for.
  String? _openedFor;

  Future<void> _onStarted(
    OilChangeLogStarted event,
    Emitter<OilChangeLogState> emit,
  ) async {
    emit(const OilChangeLogLoadInProgress());
    // Retry keeps the vehicle the form was opened for.
    final vehicleId = _openedFor = event.vehicleId ?? _openedFor;
    final result = await _watchVehicleSelection(
      WatchVehicleSelectionParams(vehicleId: vehicleId),
    ).first;
    emit(switch (result) {
      Success(data: VehicleSelection(selected: null)) =>
        const OilChangeLogNoVehicle(),
      Success(
        data: VehicleSelection(:final Vehicle selected, :final vehicles),
      ) =>
        OilChangeLogReady(selected, vehicles),
      Err(:final failure) => OilChangeLogLoadFailure(failure),
    });
  }

  /// Switches the form to another vehicle; the field values stay.
  void _onVehicleSelected(
    OilChangeLogVehicleSelected event,
    Emitter<OilChangeLogState> emit,
  ) {
    final current = state;
    if (current is! OilChangeLogLoaded ||
        !current.acceptsSubmit ||
        !current.vehicles.contains(event.vehicle)) {
      return;
    }
    emit(OilChangeLogReady(event.vehicle, current.vehicles));
  }

  Future<void> _onSubmitted(
    OilChangeLogSubmitted event,
    Emitter<OilChangeLogState> emit,
  ) async {
    final current = state;
    if (current is! OilChangeLogLoaded || !current.acceptsSubmit) return;
    final vehicle = current.vehicle;
    final vehicles = current.vehicles;
    emit(OilChangeLogSubmitInProgress(vehicle, vehicles));

    final result = await _logOilChange(
      LogOilChangeParams(
        OilChangeDetails(
          vehicleId: vehicle.id,
          date: event.date,
          odometerKm: event.odometerKm,
          cost: event.cost,
          oilDescription: event.oilDescription,
        ),
      ),
    );
    switch (result) {
      case Err(:final failure):
        emit(OilChangeLogSubmitFailure(vehicle, vehicles, failure));
      case Success(data: final allowed):
        // The saved change may have raised the odometer.
        final latest = await _getVehicle(GetVehicleParams(vehicle.id));
        await _syncReminders(
          SyncOilRemindersParams([
            switch (latest) {
              Success(:final data) => data,
              Err() => vehicle,
            },
          ]),
        );
        emit(
          OilChangeLogSubmitSuccess(
            vehicle,
            vehicles,
            permissionDenied: !allowed,
          ),
        );
    }
  }
}
