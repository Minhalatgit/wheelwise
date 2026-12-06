import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/entities/vehicle_selection.dart';
import '../../../vehicles/domain/usecases/get_vehicle.dart';
import '../../../vehicles/domain/usecases/watch_vehicle_selection.dart';
import '../../domain/entities/fuel_entry.dart';
import '../../domain/entities/fuel_entry_details.dart';
import '../../domain/usecases/add_fuel_entry.dart';
import '../../domain/usecases/delete_fuel_entry.dart';
import '../../domain/usecases/get_fuel_entry.dart';
import '../../domain/usecases/update_fuel_entry.dart';

part 'fuel_form_event.dart';
part 'fuel_form_state.dart';

/// The add / edit fuel form. Field values live in the page. A new entry is
/// opens for the default vehicle, which the user can change; an edited one
/// stays with its vehicle.
class FuelFormBloc extends Bloc<FuelFormEvent, FuelFormState> {
  FuelFormBloc({
    required this._watchVehicleSelection,
    required this._getVehicle,
    required this._getFuelEntry,
    required this._addFuelEntry,
    required this._updateFuelEntry,
    required this._deleteFuelEntry,
  }) : super(const FuelFormInitial()) {
    on<FuelFormStarted>(_onStarted, transformer: restartable());
    on<FuelFormVehicleSelected>(_onVehicleSelected);
    on<FuelFormSubmitted>(_onSubmitted, transformer: droppable());
    on<FuelFormDeleted>(_onDeleted, transformer: droppable());
  }

  final WatchVehicleSelection _watchVehicleSelection;
  final GetVehicle _getVehicle;
  final GetFuelEntry _getFuelEntry;
  final AddFuelEntry _addFuelEntry;
  final UpdateFuelEntry _updateFuelEntry;
  final DeleteFuelEntry _deleteFuelEntry;

  /// The vehicle id the new-entry form was opened for.
  String? _openedFor;

  Future<void> _onStarted(
    FuelFormStarted event,
    Emitter<FuelFormState> emit,
  ) async {
    emit(const FuelFormLoadInProgress());
    final id = event.entryId;
    if (id == null) {
      // Retry keeps the vehicle the form was opened for.
      final vehicleId = _openedFor = event.vehicleId ?? _openedFor;
      final result = await _watchVehicleSelection(
        WatchVehicleSelectionParams(vehicleId: vehicleId),
      ).first;
      emit(switch (result) {
        Success(data: VehicleSelection(selected: null)) =>
          const FuelFormNoVehicle(),
        Success(
          data: VehicleSelection(:final Vehicle selected, :final vehicles),
        ) =>
          FuelFormReady(vehicle: selected, vehicles: vehicles),
        Err(:final failure) => FuelFormLoadFailure(failure: failure),
      });
      return;
    }

    switch (await _getFuelEntry(GetFuelEntryParams(id))) {
      case Err(:final failure):
        emit(FuelFormLoadFailure(entryId: id, failure: failure));
      case Success(data: final entry):
        final vehicle = await _getVehicle(GetVehicleParams(entry.vehicleId));
        emit(switch (vehicle) {
          Success(:final data) => FuelFormReady(vehicle: data, entry: entry),
          Err(:final failure) => FuelFormLoadFailure(
            entryId: id,
            failure: failure,
          ),
        });
    }
  }

  /// Switches a new entry to another vehicle; the field values stay.
  void _onVehicleSelected(
    FuelFormVehicleSelected event,
    Emitter<FuelFormState> emit,
  ) {
    final current = state;
    if (current is! FuelFormLoaded ||
        !current.acceptsActions ||
        current.entry != null ||
        !current.vehicles.contains(event.vehicle)) {
      return;
    }
    emit(FuelFormReady(vehicle: event.vehicle, vehicles: current.vehicles));
  }

  Future<void> _onSubmitted(
    FuelFormSubmitted event,
    Emitter<FuelFormState> emit,
  ) async {
    final current = state;
    if (current is! FuelFormLoaded || !current.acceptsActions) return;
    final FuelFormLoaded(:vehicle, :vehicles, :entry) = current;
    emit(
      FuelFormSubmitInProgress(
        vehicle: vehicle,
        vehicles: vehicles,
        entry: entry,
      ),
    );

    final result = entry == null
        ? await _addFuelEntry(
            AddFuelEntryParams(vehicleId: vehicle.id, details: event.details),
          )
        : await _updateFuelEntry(
            UpdateFuelEntryParams(original: entry, details: event.details),
          );
    emit(switch (result) {
      Success() => FuelFormSubmitSuccess(
        vehicle: vehicle,
        vehicles: vehicles,
        entry: entry,
      ),
      Err(:final failure) => FuelFormSubmitFailure(
        vehicle: vehicle,
        vehicles: vehicles,
        entry: entry,
        failure: failure,
      ),
    });
  }

  Future<void> _onDeleted(
    FuelFormDeleted event,
    Emitter<FuelFormState> emit,
  ) async {
    final current = state;
    if (current is! FuelFormLoaded || !current.acceptsActions) return;
    final FuelFormLoaded(:vehicle, :vehicles, :entry) = current;
    if (entry == null) return;
    emit(
      FuelFormSubmitInProgress(
        vehicle: vehicle,
        vehicles: vehicles,
        entry: entry,
      ),
    );

    final result = await _deleteFuelEntry(DeleteFuelEntryParams(entry.id));
    emit(switch (result) {
      Success() => FuelFormDeleteSuccess(
        vehicle: vehicle,
        vehicles: vehicles,
        entry: entry,
      ),
      Err(:final failure) => FuelFormSubmitFailure(
        vehicle: vehicle,
        vehicles: vehicles,
        entry: entry,
        failure: failure,
      ),
    });
  }
}
