import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/usecases/set_default_vehicle.dart';
import '../../../vehicles/domain/usecases/watch_vehicles.dart';
import '../../domain/entities/location_access.dart';
import '../../domain/usecases/get_location_access.dart';
import '../../domain/usecases/open_location_settings.dart';
import '../../domain/usecases/request_location_access.dart';

part 'trip_settings_event.dart';
part 'trip_settings_state.dart';

/// The default vehicle and the location permission.
class TripSettingsBloc extends Bloc<TripSettingsEvent, TripSettingsState> {
  TripSettingsBloc({
    required this._watchVehicles,
    required this._setDefaultVehicle,
    required this._getLocationAccess,
    required this._requestLocationAccess,
    required this._openLocationSettings,
  }) : super(const TripSettingsInitial()) {
    on<TripSettingsRequested>(_onRequested, transformer: restartable());
    on<TripSettingsAccessRefreshed>(_onRefreshed, transformer: restartable());
    on<TripSettingsLocationActionRequested>(
      _onLocationAction,
      transformer: droppable(),
    );
    on<TripSettingsDefaultVehicleSelected>(
      _onSelected,
      transformer: droppable(),
    );
  }

  final WatchVehicles _watchVehicles;
  final SetDefaultVehicle _setDefaultVehicle;
  final GetLocationAccess _getLocationAccess;
  final RequestLocationAccess _requestLocationAccess;
  final OpenLocationSettings _openLocationSettings;

  /// `null` until known.
  LocationAccess? _access;

  Future<void> _onRequested(
    TripSettingsRequested event,
    Emitter<TripSettingsState> emit,
  ) async {
    emit(const TripSettingsLoadInProgress());
    if (await _getLocationAccess(const NoParams()) case Success(:final data)) {
      _access = data;
    }
    if (emit.isDone) return;
    await emit.forEach(
      _watchVehicles(const NoParams()),
      onData: (result) => switch (result) {
        Success(:final data) => TripSettingsLoadSuccess(data, _access),
        Err(:final failure) => switch (state) {
          TripSettingsLoaded(:final vehicles) => TripSettingsActionFailure(
            vehicles,
            _access,
            failure,
          ),
          _ => TripSettingsLoadFailure(failure),
        },
      },
    );
  }

  Future<void> _onRefreshed(
    TripSettingsAccessRefreshed event,
    Emitter<TripSettingsState> emit,
  ) async {
    if (await _getLocationAccess(const NoParams()) case Success(:final data)) {
      _access = data;
      _emitAccess(emit);
    }
  }

  Future<void> _onLocationAction(
    TripSettingsLocationActionRequested event,
    Emitter<TripSettingsState> emit,
  ) async {
    final access = _access;
    if (access == null || access == LocationAccess.granted) return;
    if (access == LocationAccess.denied) {
      switch (await _requestLocationAccess(const NoParams())) {
        case Success(:final data):
          _access = data;
          _emitAccess(emit);
        case Err(:final failure):
          _emitFailure(emit, failure);
      }
    } else if (await _openLocationSettings(access) case Err(:final failure)) {
      _emitFailure(emit, failure);
    }
  }

  Future<void> _onSelected(
    TripSettingsDefaultVehicleSelected event,
    Emitter<TripSettingsState> emit,
  ) async {
    if (await _setDefaultVehicle(SetDefaultVehicleParams(event.vehicleId))
        case Err(:final failure)) {
      _emitFailure(emit, failure);
    }
  }

  void _emitAccess(Emitter<TripSettingsState> emit) {
    if (state case TripSettingsLoaded(:final vehicles)) {
      emit(TripSettingsLoadSuccess(vehicles, _access));
    }
  }

  void _emitFailure(Emitter<TripSettingsState> emit, Failure failure) {
    if (state case TripSettingsLoaded(:final vehicles)) {
      emit(TripSettingsActionFailure(vehicles, _access, failure));
    }
  }
}
