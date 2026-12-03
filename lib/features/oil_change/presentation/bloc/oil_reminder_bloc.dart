import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../vehicles/domain/usecases/watch_vehicles.dart';
import '../../domain/usecases/sync_oil_reminders.dart';

part 'oil_reminder_event.dart';
part 'oil_reminder_state.dart';

/// App-wide: while signed in, keeps this device's oil change notifications
/// up to date as the vehicles (odometer) change.
class OilReminderBloc extends Bloc<OilReminderEvent, OilReminderState> {
  OilReminderBloc({required this._watchVehicles, required this._syncReminders})
    : super(const OilReminderIdle()) {
    // Stopping cancels the running watch.
    on<OilReminderEvent>(_onEvent, transformer: restartable());
  }

  final WatchVehicles _watchVehicles;
  final SyncOilReminders _syncReminders;

  Future<void> _onEvent(
    OilReminderEvent event,
    Emitter<OilReminderState> emit,
  ) async {
    switch (event) {
      case OilReminderStarted():
        emit(const OilReminderWatching());
        await emit.forEach(
          // asyncMap: one sync at a time, in order.
          _watchVehicles(const NoParams()).asyncMap((result) async {
            if (result case Success(:final data)) {
              await _syncReminders(
                SyncOilRemindersParams(
                  data,
                  allVehicleIds: {for (final v in data) v.id},
                ),
              );
            }
          }),
          onData: (_) => const OilReminderWatching(),
        );
      case OilReminderStopped():
        emit(const OilReminderIdle());
        await _syncReminders(
          const SyncOilRemindersParams([], allVehicleIds: {}),
        );
    }
  }
}
