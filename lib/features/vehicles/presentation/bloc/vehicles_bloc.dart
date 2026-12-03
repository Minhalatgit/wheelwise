import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/usecases/delete_vehicle.dart';
import '../../domain/usecases/set_default_vehicle.dart';
import '../../domain/usecases/watch_vehicles.dart';

part 'vehicles_event.dart';
part 'vehicles_state.dart';

/// The Garage tab: the user's vehicles, live through Realtime.
///
/// Deleting a vehicle or changing the default vehicle doesn't touch the list
/// here; the change arrives through the vehicles stream, including what the
/// database triggers do to the other vehicles.
class VehiclesBloc extends Bloc<VehiclesEvent, VehiclesState> {
  VehiclesBloc({
    required this._watchVehicles,
    required this._deleteVehicle,
    required this._setDefaultVehicle,
  }) : super(const VehiclesInitial()) {
    // Requested and Refreshed share one restartable handler, so a refresh
    // replaces the running subscription instead of adding a second one.
    on<VehiclesSubscriptionEvent>(_onSubscription, transformer: restartable());
    on<DefaultVehicleSelected>(
      _onDefaultVehicleSelected,
      transformer: droppable(),
    );
    on<VehicleDeleted>(_onVehicleDeleted, transformer: droppable());
  }

  final WatchVehicles _watchVehicles;
  final DeleteVehicle _deleteVehicle;
  final SetDefaultVehicle _setDefaultVehicle;

  /// Subscribes to the vehicles stream. [VehiclesRefreshed] (pull-to-refresh)
  /// keeps the current list on screen while the new subscription loads; a
  /// failure while a list is shown keeps it and emits [VehiclesActionFailure].
  Future<void> _onSubscription(
    VehiclesSubscriptionEvent event,
    Emitter<VehiclesState> emit,
  ) {
    if (event is VehiclesRequested || state is! VehiclesLoaded) {
      emit(const VehiclesLoadInProgress());
    }
    return emit.forEach(
      _watchVehicles(const NoParams()),
      onData: (result) => switch (result) {
        Success(:final data) => VehiclesLoadSuccess(data),
        Err(:final failure) => switch (state) {
          VehiclesLoaded(:final vehicles) => VehiclesActionFailure(
            vehicles: vehicles,
            failure: failure,
          ),
          _ => VehiclesLoadFailure(failure),
        },
      },
    );
  }

  Future<void> _onDefaultVehicleSelected(
    DefaultVehicleSelected event,
    Emitter<VehiclesState> emit,
  ) async {
    if (event.vehicle.isDefault || state is! VehiclesLoaded) return;
    final result = await _setDefaultVehicle(
      SetDefaultVehicleParams(event.vehicle.id),
    );
    if (state case VehiclesLoaded(:final vehicles)) {
      emit(switch (result) {
        Success() => DefaultVehicleChangeSuccess(
          vehicles: vehicles,
          vehicle: event.vehicle,
        ),
        Err(:final failure) => VehiclesActionFailure(
          vehicles: vehicles,
          failure: failure,
        ),
      });
    }
  }

  Future<void> _onVehicleDeleted(
    VehicleDeleted event,
    Emitter<VehiclesState> emit,
  ) async {
    if (state is! VehiclesLoaded) return;
    final result = await _deleteVehicle(DeleteVehicleParams(event.vehicle.id));
    if (state case VehiclesLoaded(:final vehicles)) {
      emit(switch (result) {
        Success() => VehicleDeleteSuccess(vehicles: vehicles),
        Err(:final failure) => VehiclesActionFailure(
          vehicles: vehicles,
          failure: failure,
        ),
      });
    }
  }
}
