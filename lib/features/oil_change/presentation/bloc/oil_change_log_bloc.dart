import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/usecases/get_vehicle.dart';
import '../../../vehicles/domain/usecases/watch_default_vehicle.dart';
import '../../domain/entities/oil_change_details.dart';
import '../../domain/usecases/log_oil_change.dart';
import '../../domain/usecases/sync_oil_reminders.dart';

part 'oil_change_log_event.dart';
part 'oil_change_log_state.dart';

/// The "Log an oil change" form, for the default vehicle.
class OilChangeLogBloc extends Bloc<OilChangeLogEvent, OilChangeLogState> {
  OilChangeLogBloc({
    required this._watchDefaultVehicle,
    required this._getVehicle,
    required this._logOilChange,
    required this._syncReminders,
  }) : super(const OilChangeLogInitial()) {
    on<OilChangeLogStarted>(_onStarted, transformer: restartable());
    on<OilChangeLogSubmitted>(_onSubmitted, transformer: droppable());
  }

  final WatchDefaultVehicle _watchDefaultVehicle;
  final GetVehicle _getVehicle;
  final LogOilChange _logOilChange;
  final SyncOilReminders _syncReminders;

  Future<void> _onStarted(
    OilChangeLogStarted event,
    Emitter<OilChangeLogState> emit,
  ) async {
    emit(const OilChangeLogLoadInProgress());
    final result = await _watchDefaultVehicle(const NoParams()).first;
    emit(switch (result) {
      Success(data: null) => const OilChangeLogNoVehicle(),
      Success(data: final Vehicle vehicle) => OilChangeLogReady(vehicle),
      Err(:final failure) => OilChangeLogLoadFailure(failure),
    });
  }

  Future<void> _onSubmitted(
    OilChangeLogSubmitted event,
    Emitter<OilChangeLogState> emit,
  ) async {
    final current = state;
    if (current is! OilChangeLogLoaded || !current.acceptsSubmit) return;
    final vehicle = current.vehicle;
    emit(OilChangeLogSubmitInProgress(vehicle));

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
        emit(OilChangeLogSubmitFailure(vehicle, failure));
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
        emit(OilChangeLogSubmitSuccess(vehicle, permissionDenied: !allowed));
    }
  }
}
