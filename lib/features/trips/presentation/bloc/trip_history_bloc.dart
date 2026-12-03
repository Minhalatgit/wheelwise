import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/usecases/watch_default_vehicle.dart';
import '../../domain/entities/trip_history.dart';
import '../../domain/usecases/get_trip_history.dart';

part 'trip_history_event.dart';
part 'trip_history_state.dart';

/// The default vehicle's trips.
class TripHistoryBloc extends Bloc<TripHistoryEvent, TripHistoryState> {
  TripHistoryBloc({
    required this._watchDefaultVehicle,
    required this._getTripHistory,
  }) : super(const TripHistoryInitial()) {
    // One restartable handler, so a refresh replaces the subscription.
    on<TripHistoryEvent>(_onEvent, transformer: restartable());
  }

  final WatchDefaultVehicle _watchDefaultVehicle;
  final GetTripHistory _getTripHistory;

  Future<void> _onEvent(
    TripHistoryEvent event,
    Emitter<TripHistoryState> emit,
  ) async {
    final keepsContent =
        event is TripHistoryRefreshed &&
        (state is TripHistoryLoaded || state is TripHistoryNoVehicle);
    if (!keepsContent) emit(const TripHistoryLoadInProgress());

    await emit.forEach(
      _watchDefaultVehicle(const NoParams()).asyncMap(_load),
      onData: (next) => next(state),
    );
  }

  Future<TripHistoryState Function(TripHistoryState)> _load(
    Result<Vehicle?> result,
  ) async {
    switch (result) {
      case Err(:final failure):
        return (current) => _failed(current, failure);
      case Success(data: null):
        return (_) => const TripHistoryNoVehicle();
      case Success(data: final vehicle?):
        final history = await _getTripHistory(vehicle.id);
        return (current) => switch (history) {
          Success(:final data) => TripHistoryLoadSuccess(vehicle, data),
          // Never keep another vehicle's trips on screen.
          Err(:final failure) =>
            current is TripHistoryLoaded && current.vehicle.id != vehicle.id
                ? TripHistoryLoadFailure(failure)
                : _failed(current, failure),
        };
    }
  }

  TripHistoryState _failed(TripHistoryState current, Failure failure) =>
      current is TripHistoryLoaded
      ? TripHistoryRefreshFailure(current.vehicle, current.history, failure)
      : TripHistoryLoadFailure(failure);
}
