import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/usecases/get_vehicle.dart';
import '../../domain/entities/trip.dart';
import '../../domain/usecases/delete_trip.dart';
import '../../domain/usecases/get_trip.dart';

part 'trip_detail_event.dart';
part 'trip_detail_state.dart';

class TripDetailBloc extends Bloc<TripDetailEvent, TripDetailState> {
  TripDetailBloc({
    required this._getTrip,
    required this._getVehicle,
    required this._deleteTrip,
  }) : super(const TripDetailInitial()) {
    on<TripDetailRequested>(_onRequested, transformer: restartable());
    on<TripDetailDeleted>(_onDeleted, transformer: droppable());
  }

  final GetTrip _getTrip;
  final GetVehicle _getVehicle;
  final DeleteTrip _deleteTrip;

  Future<void> _onRequested(
    TripDetailRequested event,
    Emitter<TripDetailState> emit,
  ) async {
    emit(const TripDetailLoadInProgress());
    switch (await _getTrip(event.tripId)) {
      case Err(:final failure):
        emit(TripDetailLoadFailure(event.tripId, failure));
      case Success(:final data):
        // The vehicle's name is extra: the trip shows without it.
        final vehicle = switch (await _getVehicle(
          GetVehicleParams(data.vehicleId),
        )) {
          Success(data: final vehicle) => vehicle,
          Err() => null,
        };
        emit(TripDetailLoadSuccess(data, vehicle));
    }
  }

  Future<void> _onDeleted(
    TripDetailDeleted event,
    Emitter<TripDetailState> emit,
  ) async {
    final current = state;
    if (current is! TripDetailLoaded || current is TripDetailDeleteSuccess) {
      return;
    }
    emit(TripDetailDeleteInProgress(current.trip, current.vehicle));
    emit(switch (await _deleteTrip(current.trip.id)) {
      Success() => TripDetailDeleteSuccess(current.trip, current.vehicle),
      Err(:final failure) => TripDetailDeleteFailure(
        current.trip,
        current.vehicle,
        failure,
      ),
    });
  }
}
