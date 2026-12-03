import 'dart:developer';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../notifications/domain/usecases/mark_notification_read.dart';
import '../../domain/entities/push_message.dart';
import '../../domain/usecases/register_device.dart';
import '../../domain/usecases/request_push_permission.dart';
import '../../domain/usecases/save_device_id.dart';
import '../../domain/usecases/unregister_device.dart';
import '../../domain/usecases/watch_device_ids.dart';
import '../../domain/usecases/watch_foreground_pushes.dart';
import '../../domain/usecases/watch_opened_pushes.dart';

part 'push_event.dart';
part 'push_state.dart';

/// App-wide: keeps this device registered while a user is signed in and
/// reports incoming pushes. Failures are only logged, since there is no
/// screen to show them on.
class PushBloc extends Bloc<PushEvent, PushState> {
  PushBloc({
    required this._registerDevice,
    required this._requestPermission,
    required this._unregisterDevice,
    required this._watchDeviceIds,
    required this._saveDeviceId,
    required this._watchOpenedPushes,
    required this._watchForegroundPushes,
    required this._markNotificationRead,
  }) : super(const PushIdle()) {
    // One handler for both, so stopping cancels the running subscriptions.
    on<PushEvent>(
      (event, emit) => switch (event) {
        PushStarted() => _onStarted(emit),
        PushStopped() => _onStopped(emit),
      },
      transformer: restartable(),
    );
  }

  final RegisterDevice _registerDevice;
  final RequestPushPermission _requestPermission;
  final UnregisterDevice _unregisterDevice;
  final WatchDeviceIds _watchDeviceIds;
  final SaveDeviceId _saveDeviceId;
  final WatchOpenedPushes _watchOpenedPushes;
  final WatchForegroundPushes _watchForegroundPushes;
  final MarkNotificationRead _markNotificationRead;

  Future<void> _onStarted(Emitter<PushState> emit) async {
    // Subscribe first: the ID arrives as soon as the device registers.
    final subscriptions = Future.wait([
      emit.onEach(
        _watchDeviceIds(const NoParams()),
        onData: (id) => _saveDeviceId(SaveDeviceIdParams(id)).then(_log),
        onError: _logError,
      ),
      emit.onEach(
        _watchOpenedPushes(const NoParams()),
        onData: (message) => _onOpened(message, emit),
        onError: _logError,
      ),
      emit.onEach(
        _watchForegroundPushes(const NoParams()),
        onData: (message) => emit(PushReceived(message)),
        onError: _logError,
      ),
    ]);
    _log(await _registerDevice(const NoParams()));
    // Last: the prompt stays open until the user answers it.
    _log(await _requestPermission(const NoParams()));
    await subscriptions;
  }

  /// Covers a session that ended without Log out (expired, account deleted).
  Future<void> _onStopped(Emitter<PushState> emit) async {
    emit(const PushIdle());
    _log(await _unregisterDevice(const NoParams()));
  }

  void _onOpened(PushMessage message, Emitter<PushState> emit) {
    emit(PushOpened(message));
    final id = message.notificationId;
    if (id != null) {
      _markNotificationRead(MarkNotificationReadParams(id)).then(_log);
    }
  }

  void _log(Result<void> result) {
    if (result case Err(:final failure)) log('Push: $failure');
  }

  void _logError(Object error, StackTrace stackTrace) =>
      log('Push stream', error: error, stackTrace: stackTrace);
}
