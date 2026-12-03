import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/entities/vehicle_details.dart';
import '../../domain/usecases/add_vehicle.dart';
import '../../domain/usecases/delete_vehicle.dart';
import '../../domain/usecases/get_vehicle.dart';
import '../../domain/usecases/update_vehicle.dart';

part 'vehicle_form_event.dart';
part 'vehicle_form_state.dart';

/// The add / edit vehicle form. Field values live in the page; the Bloc
/// loads the vehicle (edit only) and saves or deletes it.
class VehicleFormBloc extends Bloc<VehicleFormEvent, VehicleFormState> {
  VehicleFormBloc({
    required this._getVehicle,
    required this._addVehicle,
    required this._updateVehicle,
    required this._deleteVehicle,
  }) : super(const VehicleFormInitial()) {
    on<VehicleFormStarted>(_onStarted, transformer: restartable());
    on<VehicleFormSubmitted>(_onSubmitted, transformer: droppable());
    on<VehicleFormDeleted>(_onDeleted, transformer: droppable());
  }

  final GetVehicle _getVehicle;
  final AddVehicle _addVehicle;
  final UpdateVehicle _updateVehicle;
  final DeleteVehicle _deleteVehicle;

  Future<void> _onStarted(
    VehicleFormStarted event,
    Emitter<VehicleFormState> emit,
  ) async {
    final id = event.vehicleId;
    if (id == null) {
      emit(const VehicleFormReady());
      return;
    }
    emit(const VehicleFormLoadInProgress());
    final result = await _getVehicle(GetVehicleParams(id));
    emit(switch (result) {
      Success(:final data) => VehicleFormReady(vehicle: data),
      Err(:final failure) => VehicleFormLoadFailure(
        vehicleId: id,
        failure: failure,
      ),
    });
  }

  Future<void> _onSubmitted(
    VehicleFormSubmitted event,
    Emitter<VehicleFormState> emit,
  ) async {
    final current = state;
    if (current is! VehicleFormLoaded || !current.acceptsActions) return;
    final vehicle = current.vehicle;
    emit(VehicleFormSubmitInProgress(vehicle: vehicle));

    final result = vehicle == null
        ? await _addVehicle(AddVehicleParams(event.details))
        : await _updateVehicle(
            UpdateVehicleParams(id: vehicle.id, details: event.details),
          );
    emit(switch (result) {
      Success() => VehicleFormSubmitSuccess(vehicle: vehicle),
      Err(:final failure) => VehicleFormSubmitFailure(
        vehicle: vehicle,
        failure: failure,
      ),
    });
  }

  Future<void> _onDeleted(
    VehicleFormDeleted event,
    Emitter<VehicleFormState> emit,
  ) async {
    final current = state;
    if (current is! VehicleFormLoaded || !current.acceptsActions) return;
    final vehicle = current.vehicle;
    if (vehicle == null) return;
    emit(VehicleFormSubmitInProgress(vehicle: vehicle));

    final result = await _deleteVehicle(DeleteVehicleParams(vehicle.id));
    emit(switch (result) {
      Success() => VehicleFormDeleteSuccess(vehicle: vehicle),
      Err(:final failure) => VehicleFormSubmitFailure(
        vehicle: vehicle,
        failure: failure,
      ),
    });
  }
}
