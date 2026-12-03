import 'dart:developer';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/active_trip.dart';
import '../../domain/entities/location_access.dart';
import '../../domain/entities/trip.dart';
import '../../domain/usecases/discard_trip.dart';
import '../../domain/usecases/end_trip.dart';
import '../../domain/usecases/get_location_access.dart';
import '../../domain/usecases/open_location_settings.dart';
import '../../domain/usecases/request_location_access.dart';
import '../../domain/usecases/resume_trip.dart';
import '../../domain/usecases/start_trip.dart';
import '../../domain/usecases/stop_trip_recording.dart';
import '../../domain/usecases/watch_active_trip.dart';

part 'trip_recording_event.dart';
part 'trip_recording_state.dart';

/// The one unfinished trip. App-wide: Home and the live trip screen show it.
class TripRecordingBloc extends Bloc<TripRecordingEvent, TripRecordingState> {
  TripRecordingBloc({
    required this._watchActiveTrip,
    required this._startTrip,
    required this._endTrip,
    required this._resumeTrip,
    required this._discardTrip,
    required this._stopTripRecording,
    required this._getLocationAccess,
    required this._requestLocationAccess,
    required this._openLocationSettings,
  }) : super(const TripRecordingInitial()) {
    // One restartable handler, so stopping cancels the watch.
    on<TripRecordingWatchEvent>(_onWatch, transformer: restartable());
    on<TripRecordingActionEvent>(_onAction, transformer: droppable());
  }

  final WatchActiveTrip _watchActiveTrip;
  final StartTrip _startTrip;
  final EndTrip _endTrip;
  final ResumeTrip _resumeTrip;
  final DiscardTrip _discardTrip;
  final StopTripRecording _stopTripRecording;
  final GetLocationAccess _getLocationAccess;
  final RequestLocationAccess _requestLocationAccess;
  final OpenLocationSettings _openLocationSettings;

  /// Readings are ignored while an action changes the trip.
  bool _acting = false;

  Future<void> _onWatch(
    TripRecordingWatchEvent event,
    Emitter<TripRecordingState> emit,
  ) async {
    switch (event) {
      case TripRecordingStopped():
        emit(const TripRecordingInitial());
        if (await _stopTripRecording(const NoParams()) case Err(
          :final failure,
        )) {
          log('Could not stop trip recording', error: failure);
        }
      case TripRecordingStarted():
        await emit.forEach(
          _watchActiveTrip(const NoParams()),
          onData: _onReading,
        );
    }
  }

  TripRecordingState _onReading(Result<ActiveTrip?> reading) {
    if (_acting) return state;
    switch (reading) {
      case Success(:final data?):
        return TripInProgress(data);
      case Success():
        return switch (state) {
          TripRecordingInitial() || TripInProgress() => const TripIdle(),
          _ => state,
        };
      case Err(:final failure):
        log('Could not read the trip', error: failure);
        return state is TripRecordingInitial ? const TripIdle() : state;
    }
  }

  Future<void> _onAction(
    TripRecordingActionEvent event,
    Emitter<TripRecordingState> emit,
  ) async {
    switch (event) {
      case TripStartRequested():
        if (state is TripInProgress) return;
        emit(const TripStartInProgress());
        await _handleAccess(
          await _getLocationAccess(const NoParams()),
          emit,
          onDenied: const TripPermissionExplanation(),
        );
      case TripPermissionRequested():
        if (state is TripInProgress) return;
        emit(const TripStartInProgress());
        await _handleAccess(
          await _requestLocationAccess(const NoParams()),
          emit,
          onDenied: const TripPermissionBlocked(LocationAccess.denied),
        );
      case TripPermissionSettingsOpened():
        if (state case TripPermissionBlocked(:final access)) {
          if (await _openLocationSettings(access) case Err(:final failure)) {
            emit(TripStartFailure(failure));
          }
        }
      case TripPermissionRechecked():
        if (state is! TripPermissionBlocked) return;
        if (await _getLocationAccess(const NoParams()) case Success(
          data: LocationAccess.granted,
        )) {
          emit(const TripIdle());
        }
      case TripEndRequested():
        await _change(emit, (trip) async {
          return switch (await _endTrip(const NoParams())) {
            Success(:final data) => TripSaveSuccess(data),
            Err(:final failure) => TripInProgress(trip, failure: failure),
          };
        });
      case TripResumeRequested():
        await _change(emit, (trip) async {
          return switch (await _resumeTrip(const NoParams())) {
            Success() => TripInProgress(trip),
            Err(:final failure) => TripInProgress(trip, failure: failure),
          };
        });
      case TripDiscardRequested():
        await _change(emit, (trip) async {
          return switch (await _discardTrip(const NoParams())) {
            Success() => const TripDiscardSuccess(),
            Err(:final failure) => TripInProgress(trip, failure: failure),
          };
        });
    }
  }

  Future<void> _handleAccess(
    Result<LocationAccess> result,
    Emitter<TripRecordingState> emit, {
    required TripRecordingState onDenied,
  }) async {
    switch (result) {
      case Err(:final failure):
        emit(TripStartFailure(failure));
      case Success(data: LocationAccess.granted):
        if (await _startTrip(const NoParams()) case Err(:final failure)) {
          emit(TripStartFailure(failure));
        }
      // Otherwise the next reading shows the running trip.
      case Success(data: LocationAccess.denied):
        emit(onDenied);
      case Success(:final data):
        emit(TripPermissionBlocked(data));
    }
  }

  Future<void> _change(
    Emitter<TripRecordingState> emit,
    Future<TripRecordingState> Function(ActiveTrip trip) action,
  ) async {
    final current = state;
    if (current is! TripInProgress) return;
    _acting = true;
    emit(TripInProgress(current.trip, isBusy: true));
    final next = await action(current.trip);
    _acting = false;
    emit(next);
  }
}
