import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/usecases/get_vehicle.dart';
import '../../../vehicles/domain/usecases/watch_default_vehicle.dart';
import '../../domain/entities/fuel_entry.dart';
import '../../domain/entities/fuel_entry_details.dart';
import '../../domain/usecases/add_fuel_entry.dart';
import '../../domain/usecases/delete_fuel_entry.dart';
import '../../domain/usecases/get_fuel_entry.dart';
import '../../domain/usecases/update_fuel_entry.dart';

part 'fuel_form_event.dart';
part 'fuel_form_state.dart';

/// The add / edit fuel form. Field values live in the page. A new entry is
/// for the default vehicle; an edited one stays with its vehicle.
class FuelFormBloc extends Bloc<FuelFormEvent, FuelFormState> {
  FuelFormBloc({
    required this._watchDefaultVehicle,
    required this._getVehicle,
    required this._getFuelEntry,
    required this._addFuelEntry,
    required this._updateFuelEntry,
    required this._deleteFuelEntry,
  }) : super(const FuelFormInitial()) {
    on<FuelFormStarted>(_onStarted, transformer: restartable());
    on<FuelFormSubmitted>(_onSubmitted, transformer: droppable());
    on<FuelFormDeleted>(_onDeleted, transformer: droppable());
  }

  final WatchDefaultVehicle _watchDefaultVehicle;
  final GetVehicle _getVehicle;
  final GetFuelEntry _getFuelEntry;
  final AddFuelEntry _addFuelEntry;
  final UpdateFuelEntry _updateFuelEntry;
  final DeleteFuelEntry _deleteFuelEntry;

  Future<void> _onStarted(
    FuelFormStarted event,
    Emitter<FuelFormState> emit,
  ) async {
    emit(const FuelFormLoadInProgress());
    final id = event.entryId;
    if (id == null) {
      final result = await _watchDefaultVehicle(const NoParams()).first;
      emit(switch (result) {
        Success(data: null) => const FuelFormNoVehicle(),
        Success(data: final Vehicle vehicle) => FuelFormReady(vehicle: vehicle),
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

  Future<void> _onSubmitted(
    FuelFormSubmitted event,
    Emitter<FuelFormState> emit,
  ) async {
    final current = state;
    if (current is! FuelFormLoaded || !current.acceptsActions) return;
    final FuelFormLoaded(:vehicle, :entry) = current;
    emit(FuelFormSubmitInProgress(vehicle: vehicle, entry: entry));

    final result = entry == null
        ? await _addFuelEntry(
            AddFuelEntryParams(vehicleId: vehicle.id, details: event.details),
          )
        : await _updateFuelEntry(
            UpdateFuelEntryParams(original: entry, details: event.details),
          );
    emit(switch (result) {
      Success() => FuelFormSubmitSuccess(vehicle: vehicle, entry: entry),
      Err(:final failure) => FuelFormSubmitFailure(
        vehicle: vehicle,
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
    final FuelFormLoaded(:vehicle, :entry) = current;
    if (entry == null) return;
    emit(FuelFormSubmitInProgress(vehicle: vehicle, entry: entry));

    final result = await _deleteFuelEntry(DeleteFuelEntryParams(entry.id));
    emit(switch (result) {
      Success() => FuelFormDeleteSuccess(vehicle: vehicle, entry: entry),
      Err(:final failure) => FuelFormSubmitFailure(
        vehicle: vehicle,
        entry: entry,
        failure: failure,
      ),
    });
  }
}
